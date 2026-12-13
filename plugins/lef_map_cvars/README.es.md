[English](README.md)

# lef_map_cvars — Lefordianos Map Cvars

Ajustes del juego (cvars) para mapas sueltos, desde `addons/sourcemod/configs/lef_map_cvars.cfg`. En los
demás mapas vuelven al valor que tenían antes. Left 4 Dead 2.

## Por qué

Algunos problemas son de un solo mapa. **The Parish 2 (The Park, `c5m2_park`)** era "el mapa de los
botiquines": en versus el juego convierte la mitad de las pastillas que pone en botiquines
(`director_vs_convert_pills 0.5`, vanilla), y ese parque tiene unos 45 lugares de pastillas, más que
cualquier otro mapa. Ahí la conversión ahora es 0: las pastillas se quedan como pastillas; los botiquines
de los refugios no cambian. Los demás mapas siguen con la regla de vanilla.

## Cómo funciona

Los valores se ponen apenas empieza a cargar el mapa (antes de que se pongan los objetos) y otra vez
después de que corren las configs del servidor, así un cfg no los deshace. También funcionan los cvars
ocultos que los cfg no pueden cambiar (como `director_vs_convert_pills`).

```
"MapCvars"
{
	"c5m2_park"
	{
		"director_vs_convert_pills"	"0"
	}
}
```

Admin (root): `sm_mapcvars` muestra lo que hay y los valores actuales; `sm_mapcvars_reload` recarga el archivo.

## Todavía no probado en el juego

Compila. Para revisar: en The Park, `sm_mapcvars` muestra el 0 y el parque tiene pastillas en vez de
botiquines; en el mapa siguiente el valor vuelve a 0.5.
