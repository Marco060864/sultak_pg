forward
global type uo_transobject from transaction
end type
end forward

global type uo_transobject from transaction
end type
global uo_transobject uo_transobject

type variables
//20261224 licenza: li imposta f_verifica_licenza, li legge f_sola_consultazione
boolean ib_sola_consultazione = false
string is_motivo_licenza = ""
long il_ora_avviso = 0
end variables

on uo_transobject.create
call transaction::create
TriggerEvent( this, "constructor" )
end on

on uo_transobject.destroy
call transaction::destroy
TriggerEvent( this, "destructor" )
end on

