forward
global type w_iva_controllo_rpt from w_stampa
end type
end forward

global type w_iva_controllo_rpt from w_stampa
integer width = 4146
string title = "Controllo codici IVA - testo unico IVA 2027"
end type
global w_iva_controllo_rpt w_iva_controllo_rpt

on w_iva_controllo_rpt.create
call super::create
end on

on w_iva_controllo_rpt.destroy
call super::destroy
end on

event open;call super::open;//20261218 testo unico IVA: stampa di controllo della tabella iva (Natura, testo fino al 2026 e dal 2027, lunghezze)
dw_1.settransobject(sqlca)
if dw_1.retrieve() < 0 then
	messagebox("Controllo codici IVA", "Lettura della tabella IVA non riuscita: manca la colonna IVA_DES_2027? Eseguire lo script 26_12.", stopsign!)
end if
end event

type dw_1 from w_stampa`dw_1 within w_iva_controllo_rpt
string dataobject = "d_iva_controllo_rpt"
end type
