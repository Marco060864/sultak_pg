forward
global type w_iva_gd from w_semplice_gd
end type
type cb_controllo_2027 from uo_commandbutton within w_iva_gd
end type
end forward

global type w_iva_gd from w_semplice_gd
integer width = 5623
integer height = 2300
cb_controllo_2027 cb_controllo_2027
end type
global w_iva_gd w_iva_gd

on w_iva_gd.create
int iCurrent
call super::create
this.cb_controllo_2027=create cb_controllo_2027
iCurrent=UpperBound(this.Control)
this.Control[iCurrent+1]=this.cb_controllo_2027
end on

on w_iva_gd.destroy
call super::destroy
destroy(this.cb_controllo_2027)
end on

event resize;call super::resize;//20261229 la stampa di controllo IVA 2027 segue gli altri bottoni, a destra di Stampa
cb_controllo_2027.x=cb_stampa.x + 285
cb_controllo_2027.y=cb_stampa.y
end event

type cb_stampa from w_semplice_gd`cb_stampa within w_iva_gd
end type

type cb_ricerca from w_semplice_gd`cb_ricerca within w_iva_gd
end type

type cb_primo from w_semplice_gd`cb_primo within w_iva_gd
end type

type cb_ultimo from w_semplice_gd`cb_ultimo within w_iva_gd
end type

type cb_indietro from w_semplice_gd`cb_indietro within w_iva_gd
end type

type cb_avanti from w_semplice_gd`cb_avanti within w_iva_gd
end type

type dw_1 from w_semplice_gd`dw_1 within w_iva_gd
integer x = 27
integer width = 5504
integer height = 912
string dataobject = "d_iva_gd"
end type

type cb_inserisci from w_semplice_gd`cb_inserisci within w_iva_gd
end type

type cb_salva from w_semplice_gd`cb_salva within w_iva_gd
end type

type cb_cancella from w_semplice_gd`cb_cancella within w_iva_gd
end type

type cb_annulla from w_semplice_gd`cb_annulla within w_iva_gd
end type

type cb_ok from w_semplice_gd`cb_ok within w_iva_gd
end type

type cb_controllo_2027 from uo_commandbutton within w_iva_gd
integer x = 1742
integer y = 1132
integer width = 750
integer height = 96
integer taborder = 60
boolean bringtotop = true
integer textsize = -8
string text = "Stampa controllo IVA 2027"
end type

event clicked;call super::clicked;//20261218 testo unico IVA: stampa di controllo dei codici IVA
open(w_iva_controllo_rpt)
end event

