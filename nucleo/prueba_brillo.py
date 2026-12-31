"""Pruebas de brillo.py con programas falsos (ddcutil, brightnessctl) en una carpeta temporal.

Nunca se llama al brightnessctl ni al ddcutil reales: el PATH de cada prueba solo
tiene la carpeta falsa.
"""
import json
import os
import shutil
import subprocess
import sys
import tempfile
import unittest

BRILLO = os.path.join(os.path.dirname(os.path.abspath(__file__)), "brillo.py")

# Falso ddcutil: detect lee datos/detect.txt; getvcp lee datos/vcp_BUS.txt (sin archivo = falla);
# setvcp siempre sale bien. Todo lo que hace queda en datos/log.txt.
FALSO_DDCUTIL = """#!/bin/sh
echo "ddcutil $*" >> "{log}"
case "$1" in
  detect) /bin/cat "{datos}/detect.txt" ;;
  getvcp) /bin/cat "{datos}/vcp_$4.txt" || exit 1 ;;
  setvcp) exit 0 ;;
esac
"""

# Falso brightnessctl: -m -c backlight lee datos/bl.txt; set sale con 1 si existe datos/falla.
FALSO_BRIGHTNESSCTL = """#!/bin/sh
echo "brightnessctl $*" >> "{log}"
case "$*" in
  "-m -c backlight") /bin/cat "{datos}/bl.txt" ;;
  *) [ -f "{datos}/falla" ] && exit 1; exit 0 ;;
esac
"""

DETECT_DOS = """Display 1
   I2C bus:          /dev/i2c-5
   DRM connector:    card2-HDMI-A-1
   Monitor:          JRY:HDMI:0

Invalid display
   I2C bus:          /dev/i2c-19
   DRM connector:    card1-DP-2

Display 2
   I2C bus:          /dev/i2c-7
   DRM connector:    card1-DP-1
"""


class PruebasBrillo(unittest.TestCase):
    def setUp(self):
        self.raiz = tempfile.mkdtemp()
        self.addCleanup(shutil.rmtree, self.raiz, True)
        self.bin = os.path.join(self.raiz, "bin")
        self.datos = os.path.join(self.raiz, "datos")
        os.makedirs(self.bin)
        os.makedirs(self.datos)
        self.log = os.path.join(self.datos, "log.txt")
        self.instalar("ddcutil", FALSO_DDCUTIL)
        self.instalar("brightnessctl", FALSO_BRIGHTNESSCTL)
        self.escribir("detect.txt", DETECT_DOS)
        self.escribir("vcp_5.txt", "VCP 10 C 70 100\n")
        self.escribir("vcp_7.txt", "VCP 10 C 30 50\n")
        self.escribir("vcp_19.txt", "VCP 10 C 10 100\n")
        self.escribir("bl.txt", "nvidia_0,backlight,70,70%,100\n")

    def instalar(self, nombre, cuerpo):
        ruta = os.path.join(self.bin, nombre)
        with open(ruta, "w") as f:
            f.write(cuerpo.format(log=self.log, datos=self.datos))
        os.chmod(ruta, 0o755)

    def escribir(self, nombre, texto):
        with open(os.path.join(self.datos, nombre), "w") as f:
            f.write(texto)

    def correr(self, *args):
        # Sin /usr/bin en el PATH: el brightnessctl real no se alcanza.
        env = {"PATH": self.bin}
        r = subprocess.run([sys.executable, "-I", BRILLO, *args],
                           capture_output=True, text=True, env=env, timeout=60)
        return r.returncode, r.stdout

    def listar(self, *puertos):
        codigo, salida = self.correr("listar", *puertos)
        self.assertEqual(codigo, 0)
        return json.loads(salida)

    def lineas_log(self):
        if not os.path.exists(self.log):
            return []
        with open(self.log) as f:
            return f.read().splitlines()

    def test_laptop(self):
        datos = self.listar("eDP-1")
        self.assertEqual(datos, {"ddcutil": True, "monitores": [
            {"puerto": "eDP-1", "tipo": "laptop", "ref": "nvidia_0", "valor": 0.7, "maximo": 100}]})

    def test_externo(self):
        datos = self.listar("HDMI-A-1")
        self.assertEqual(datos["monitores"], [
            {"puerto": "HDMI-A-1", "tipo": "ddc", "ref": "5", "valor": 0.7, "maximo": 100}])

    def test_mezcla_y_orden_pedido(self):
        datos = self.listar("DP-1", "eDP-1", "HDMI-A-1")
        self.assertEqual([m["puerto"] for m in datos["monitores"]], ["DP-1", "eDP-1", "HDMI-A-1"])
        self.assertEqual(datos["monitores"][0]["ref"], "7")
        self.assertEqual(datos["monitores"][0]["valor"], 0.6)

    def test_invalid_display_omitido(self):
        self.assertEqual(self.listar("DP-2")["monitores"], [])

    def test_drm_connector_formato_viejo(self):
        self.escribir("detect.txt", DETECT_DOS.replace("DRM connector:", "DRM_connector:"))
        datos = self.listar("HDMI-A-1")
        self.assertEqual(datos["monitores"][0]["ref"], "5")

    def test_vcp_err_omitido(self):
        self.escribir("vcp_5.txt", "VCP 10 ERR\n")
        self.assertEqual(self.listar("HDMI-A-1")["monitores"], [])

    def test_detect_que_falla_omite_externos(self):
        os.remove(os.path.join(self.datos, "detect.txt"))
        self.assertEqual(self.listar("HDMI-A-1", "eDP-1")["monitores"][0]["tipo"], "laptop")

    def test_sin_ddcutil(self):
        os.remove(os.path.join(self.bin, "ddcutil"))
        datos = self.listar("HDMI-A-1", "eDP-1")
        self.assertFalse(datos["ddcutil"])
        self.assertEqual([m["tipo"] for m in datos["monitores"]], ["laptop"])

    def test_solo_edp_no_llama_detect(self):
        self.listar("eDP-1")
        self.assertFalse(any("detect" in l for l in self.lineas_log()))

    def test_poner_laptop(self):
        codigo, _ = self.correr("poner", "laptop", "nvidia_0", "100", "0.5")
        self.assertEqual(codigo, 0)
        self.assertIn("brightnessctl -q -d nvidia_0 set 50", self.lineas_log())

    def test_poner_ddc(self):
        codigo, _ = self.correr("poner", "ddc", "5", "100", "0.3")
        self.assertEqual(codigo, 0)
        self.assertIn("ddcutil setvcp 10 30 --bus 5 --noverify", self.lineas_log())

    def test_valor_acotado(self):
        self.correr("poner", "ddc", "5", "100", "0")
        self.correr("poner", "ddc", "5", "100", "5")
        self.assertIn("ddcutil setvcp 10 1 --bus 5 --noverify", self.lineas_log())
        self.assertIn("ddcutil setvcp 10 100 --bus 5 --noverify", self.lineas_log())

    def test_minimo_uno_al_redondear(self):
        self.correr("poner", "laptop", "nvidia_0", "10", "0.01")
        self.assertIn("brightnessctl -q -d nvidia_0 set 1", self.lineas_log())

    def test_maximo_cero_no_divide(self):
        codigo, _ = self.correr("poner", "ddc", "5", "0", "0.5")
        self.assertEqual(codigo, 1)
        self.assertEqual(self.lineas_log(), [])

    def test_valor_no_numerico(self):
        codigo, _ = self.correr("poner", "ddc", "5", "100", "mucho")
        self.assertEqual(codigo, 1)

    def test_poner_falla_si_programa_falla(self):
        self.escribir("falla", "")
        codigo, _ = self.correr("poner", "laptop", "nvidia_0", "100", "0.5")
        self.assertEqual(codigo, 1)

    def test_poner_ddc_sin_ddcutil(self):
        os.remove(os.path.join(self.bin, "ddcutil"))
        codigo, _ = self.correr("poner", "ddc", "5", "100", "0.5")
        self.assertEqual(codigo, 1)

    def test_tipo_desconocido(self):
        codigo, _ = self.correr("poner", "otro", "5", "100", "0.5")
        self.assertEqual(codigo, 1)

    def test_uso_sin_argumentos(self):
        codigo, _ = self.correr()
        self.assertEqual(codigo, 1)


if __name__ == "__main__":
    unittest.main()
