--- @sync entry
-- Enter en el selector de archivos: en una carpeta entra; si no, elige lo marcado o lo de abajo del cursor.
return {
	entry = function()
		local h = cx.active.current.hovered
		if h and h.cha.is_dir and #cx.active.selected == 0 then
			ya.emit("enter", {})
		else
			ya.emit("open", {})
		end
	end,
}
