import QtQuick
import Quickshell
import qs.nucleo
import "hora.js" as H

// El clima de la ciudad elegida, de Open-Meteo (gratis, sin cuenta). Solo se pide al abrir el panel, y a lo mas cada media hora.
Scope {
    id: yo
    readonly property bool quiere: Preferencias.leer("hora.clima", true) === true
    readonly property var ciudad: Preferencias.leer("hora.ciudad", null)        // { n: nombre, lat, lon }
    property var datos: null                // ver clima() en hora.js
    property string error: ""
    property bool buscando: false
    property var crudo: null
    property double cuando: 0
    onCiudadChanged: { crudo = null; datos = null; cuando = 0; }

    // ESCRITORIO_CLIMA: otro servidor, para las pruebas.
    readonly property string otro: Quickshell.env("ESCRITORIO_CLIMA") ?? ""
    function pedir(url, listo) {
        const x = new XMLHttpRequest();
        x.timeout = 10000;
        x.onreadystatechange = () => {
            if (x.readyState !== XMLHttpRequest.DONE) return;
            let d = null;
            try { d = JSON.parse(x.responseText); } catch (e) {}
            listo(x.status === 200 || otro !== "" ? d : null);
        };
        x.open("GET", url);
        x.send();
    }
    function ver() {
        if (!quiere || !ciudad || buscando) return;
        if (crudo) datos = H.clima(crudo, Date.now());
        if (Date.now() - cuando < 1800000) return;
        buscando = true;
        const de = ciudad;
        pedir((otro || "https://api.open-meteo.com") + "/v1/forecast?latitude=" + de.lat + "&longitude=" + de.lon
              + "&current=temperature_2m,weather_code,is_day&hourly=temperature_2m,weather_code,is_day&daily=weather_code,temperature_2m_max,temperature_2m_min&timezone=auto&timeformat=unixtime&forecast_days=6", r => {
            buscando = false;
            if (de !== ciudad) { ver(); return; }       // la cambiaron mientras tanto
            try { datos = H.clima(r, Date.now()); crudo = r; cuando = Date.now(); error = ""; }
            catch (e) { error = "No se pudo consultar el clima. Revisa tu conexión."; }
        });
    }

    // ---- buscar la ciudad por su nombre
    property var halladas: []
    property string nota: ""
    function buscar(texto) {
        halladas = []; nota = "Buscando…";
        pedir((otro || "https://geocoding-api.open-meteo.com") + "/v1/search?count=6&language=es&name=" + encodeURIComponent(texto), r => {
            halladas = (r?.results ?? []).map(c => ({ n: c.name, d: [c.admin1, c.country].filter(x => x).join(", "), lat: c.latitude, lon: c.longitude }));
            nota = !r ? "No se pudo buscar. Revisa tu conexión." : halladas.length === 0 ? "No se encontró esa ciudad." : "Elige la tuya:";
        });
    }
    function elegir(c) { Preferencias.poner("hora.ciudad", { n: c.n, lat: c.lat, lon: c.lon }); halladas = []; nota = ""; }
}
