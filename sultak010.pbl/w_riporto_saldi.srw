forward
global type w_riporto_saldi from w_base
end type
type st_titolo from statictext within w_riporto_saldi
end type
type st_al from statictext within w_riporto_saldi
end type
type em_al from editmask within w_riporto_saldi
end type
type st_da from statictext within w_riporto_saldi
end type
type em_da from editmask within w_riporto_saldi
end type
type cb_leggi from commandbutton within w_riporto_saldi
end type
type dw_saldi from datawindow within w_riporto_saldi
end type
type st_mappa from statictext within w_riporto_saldi
end type
type dw_mappa from datawindow within w_riporto_saldi
end type
type mle_avvisi from multilineedit within w_riporto_saldi
end type
type cb_excel from commandbutton within w_riporto_saldi
end type
type cb_riporta from commandbutton within w_riporto_saldi
end type
type cb_annulla from commandbutton within w_riporto_saldi
end type
type st_h_doc from statictext within w_riporto_saldi
end type
type st_h_stato from statictext within w_riporto_saldi
end type
type st_h_tot from statictext within w_riporto_saldi
end type
end forward

global type w_riporto_saldi from w_base
integer width = 3680
integer height = 2684
boolean resizable = false
boolean maxbox = false
long backcolor = 16777215
st_titolo st_titolo
st_al st_al
em_al em_al
st_da st_da
em_da em_da
cb_leggi cb_leggi
dw_saldi dw_saldi
st_mappa st_mappa
dw_mappa dw_mappa
mle_avvisi mle_avvisi
cb_excel cb_excel
cb_riporta cb_riporta
cb_annulla cb_annulla
st_h_doc st_h_doc
st_h_stato st_h_stato
st_h_tot st_h_tot
end type
global w_riporto_saldi w_riporto_saldi

type variables
//20270101 riporto dei saldi di inizio anno: il lavoro lo fa n_riporto_saldi
n_riporto_saldi in_riporto
end variables

forward prototypes
public subroutine wf_leggi (boolean ab_da_scelta)
public function date wf_data (string as_testo)
public subroutine wf_fascia (string as_stato, long al_colore)
end prototypes

public subroutine wf_leggi (boolean ab_da_scelta);date ldt_al, ldt_da
integer li_ret
string ls_testo

dw_saldi.reset()
dw_mappa.reset()
mle_avvisi.text = ""
cb_riporta.enabled = false
cb_annulla.enabled = false
cb_excel.enabled = false
wf_fascia("Da leggere", 16771798)
ldt_al = wf_data(em_al.text)
if isnull(ldt_al) then
	messagebox("Attenzione!", "Scrivere la data dei saldi.")
	return
end if
setnull(ldt_da)
if ab_da_scelta then ldt_da = wf_data(em_da.text)
setpointer(hourglass!)
li_ret = in_riporto.of_prepara(ldt_da, ldt_al)
if li_ret <> 1 then
	wf_fascia("Saldi non letti", 14079999)
	messagebox("Riporto saldi", in_riporto.is_err, Exclamation!)
	return
end if
em_da.text = string(in_riporto.id_da, "dd/mm/yyyy")
in_riporto.ids_saldi.sharedata(dw_saldi)
in_riporto.ids_mappa.sharedata(dw_mappa)
ls_testo = "Saldi dal " + string(in_riporto.id_da, "dd/mm/yyyy") + " al " + string(in_riporto.id_a, "dd/mm/yyyy") + &
	", aperture al " + string(in_riporto.id_ap, "dd/mm/yyyy") + ".~r~n"
if in_riporto.ib_gia_fatto then
	ls_testo += "IL RIPORTO A QUESTA DATA E' GIA' STATO FATTO: per rifarlo premere prima Annulla riporto.~r~n"
	cb_annulla.enabled = true
	wf_fascia("Riporto gia' fatto", 13434828)
else
	wf_fascia("Da riportare", 16771798)
	cb_riporta.enabled = (dw_saldi.rowcount() > 0)
end if
cb_excel.enabled = (dw_saldi.rowcount() > 0)
mle_avvisi.text = ls_testo + in_riporto.of_avvisi(0)
end subroutine

public subroutine wf_fascia (string as_stato, long al_colore);//fascia in alto come in w_new_doc: 16771798 azzurro, 13434828 verde, 14079999 rosa
string ls_doc, ls_tot

ls_doc = ""
ls_tot = ""
if as_stato <> "Da leggere" then
	ls_doc = "Saldi al " + string(in_riporto.id_a, "dd/mm/yyyy") + ", aperture al " + string(in_riporto.id_ap, "dd/mm/yyyy")
	if isnull(ls_doc) then ls_doc = ""
	ls_tot = string(dw_saldi.rowcount()) + " saldi "
end if
st_h_doc.text = " " + ls_doc
st_h_stato.text = as_stato
st_h_tot.text = ls_tot
st_h_doc.backcolor = al_colore
st_h_stato.backcolor = al_colore
st_h_tot.backcolor = al_colore
end subroutine

public function date wf_data (string as_testo);date ldt_ret

setnull(ldt_ret)
if len(as_testo) = 10 and integer(right(as_testo, 4)) > 1900 then
	ldt_ret = date(integer(right(as_testo, 4)), integer(mid(as_testo, 4, 2)), integer(left(as_testo, 2)))
	if year(ldt_ret) <= 1900 then setnull(ldt_ret)
end if
return ldt_ret
end function

on w_riporto_saldi.create
int iCurrent
call super::create
this.st_titolo=create st_titolo
this.st_al=create st_al
this.em_al=create em_al
this.st_da=create st_da
this.em_da=create em_da
this.cb_leggi=create cb_leggi
this.dw_saldi=create dw_saldi
this.st_mappa=create st_mappa
this.dw_mappa=create dw_mappa
this.mle_avvisi=create mle_avvisi
this.cb_excel=create cb_excel
this.cb_riporta=create cb_riporta
this.cb_annulla=create cb_annulla
this.st_h_doc=create st_h_doc
this.st_h_stato=create st_h_stato
this.st_h_tot=create st_h_tot
iCurrent=UpperBound(this.Control)
this.Control[iCurrent+1]=this.st_titolo
this.Control[iCurrent+2]=this.st_al
this.Control[iCurrent+3]=this.em_al
this.Control[iCurrent+4]=this.st_da
this.Control[iCurrent+5]=this.em_da
this.Control[iCurrent+6]=this.cb_leggi
this.Control[iCurrent+7]=this.dw_saldi
this.Control[iCurrent+8]=this.st_mappa
this.Control[iCurrent+9]=this.dw_mappa
this.Control[iCurrent+10]=this.mle_avvisi
this.Control[iCurrent+11]=this.cb_excel
this.Control[iCurrent+12]=this.cb_riporta
this.Control[iCurrent+13]=this.cb_annulla
this.Control[iCurrent+14]=this.st_h_doc
this.Control[iCurrent+15]=this.st_h_stato
this.Control[iCurrent+16]=this.st_h_tot
end on

on w_riporto_saldi.destroy
call super::destroy
destroy(this.st_titolo)
destroy(this.st_al)
destroy(this.em_al)
destroy(this.st_da)
destroy(this.em_da)
destroy(this.cb_leggi)
destroy(this.dw_saldi)
destroy(this.st_mappa)
destroy(this.dw_mappa)
destroy(this.mle_avvisi)
destroy(this.cb_excel)
destroy(this.cb_riporta)
destroy(this.cb_annulla)
destroy(this.st_h_doc)
destroy(this.st_h_stato)
destroy(this.st_h_tot)
end on

event open;call super::open;datawindowchild ldwc
integer li_anno

this.title = "Riporto saldi di inizio anno"
in_riporto = create n_riporto_saldi
if dw_mappa.getchild("causale_id", ldwc) = 1 then
	ldwc.settransobject(sqlca)
	ldwc.retrieve()
end if
if dw_mappa.getchild("guida_id", ldwc) = 1 then
	ldwc.settransobject(sqlca)
	ldwc.retrieve()
end if
//fino a novembre si riporta l'anno passato, a dicembre quello in corso
li_anno = year(today()) - 1
if month(today()) = 12 then li_anno ++
em_al.text = "31/12/" + string(li_anno)
post wf_leggi(false)
end event

event close;call super::close;if isvalid(in_riporto) then destroy in_riporto
end event

type st_titolo from statictext within w_riporto_saldi
integer x = 41
integer y = 148
integer width = 3560
integer height = 72
integer textsize = -9
integer weight = 400
fontcharset fontcharset = ansi!
fontpitch fontpitch = variable!
fontfamily fontfamily = swiss!
string facename = "Segoe UI"
long textcolor = 33554432
long backcolor = 16777215
string text = "Il saldo (fino + calo) alla data finale diventa un documento di apertura al giorno dopo. I movimenti vecchi restano, ma non si contano piu~'."
boolean focusrectangle = false
end type

type st_al from statictext within w_riporto_saldi
integer x = 1346
integer y = 256
integer width = 110
integer height = 72
integer textsize = -9
integer weight = 700
fontcharset fontcharset = ansi!
fontpitch fontpitch = variable!
fontfamily fontfamily = swiss!
string facename = "Segoe UI"
long textcolor = 33554432
long backcolor = 16777215
string text = "al:"
boolean focusrectangle = false
end type

type em_al from editmask within w_riporto_saldi
integer x = 1463
integer y = 244
integer width = 420
integer height = 92
integer taborder = 20
integer textsize = -9
integer weight = 400
fontcharset fontcharset = ansi!
fontpitch fontpitch = variable!
fontfamily fontfamily = swiss!
string facename = "Segoe UI"
long textcolor = 33554432
long backcolor = 16777215
alignment alignment = center!
borderstyle borderstyle = stylelowered!
maskdatatype maskdatatype = datemask!
string mask = "dd/mm/yyyy"
end type

type st_da from statictext within w_riporto_saldi
integer x = 41
integer y = 256
integer width = 850
integer height = 72
integer textsize = -9
integer weight = 700
fontcharset fontcharset = ansi!
fontpitch fontpitch = variable!
fontfamily fontfamily = swiss!
string facename = "Segoe UI"
long textcolor = 33554432
long backcolor = 16777215
string text = "Conta tutti i movimenti dal:"
boolean focusrectangle = false
end type

type em_da from editmask within w_riporto_saldi
integer x = 891
integer y = 244
integer width = 420
integer height = 92
integer taborder = 10
integer textsize = -9
integer weight = 400
fontcharset fontcharset = ansi!
fontpitch fontpitch = variable!
fontfamily fontfamily = swiss!
string facename = "Segoe UI"
long textcolor = 33554432
long backcolor = 16777215
alignment alignment = center!
borderstyle borderstyle = stylelowered!
maskdatatype maskdatatype = datemask!
string mask = "dd/mm/yyyy"
end type

type cb_leggi from commandbutton within w_riporto_saldi
integer x = 1957
integer y = 240
integer width = 420
integer height = 100
integer taborder = 30
integer textsize = -9
integer weight = 400
fontcharset fontcharset = ansi!
fontpitch fontpitch = variable!
fontfamily fontfamily = swiss!
string facename = "Segoe UI"
string text = "Leggi saldi"
end type

event clicked;//se e' cambiata la data dei saldi quella di inizio si ricalcola, altrimenti vale quella scritta
date ldt_al

ldt_al = wf_data(em_al.text)
wf_leggi(ldt_al = in_riporto.id_a)
end event

type dw_saldi from datawindow within w_riporto_saldi
integer x = 41
integer y = 372
integer width = 3570
integer height = 1040
integer taborder = 40
string dataobject = "d_riporto_saldi"
boolean vscrollbar = true
borderstyle borderstyle = stylelowered!
end type

type st_mappa from statictext within w_riporto_saldi
integer x = 41
integer y = 1444
integer width = 3560
integer height = 72
integer textsize = -9
integer weight = 700
fontcharset fontcharset = ansi!
fontpitch fontpitch = variable!
fontfamily fontfamily = swiss!
string facename = "Segoe UI"
long textcolor = 33554432
long backcolor = 16777215
string text = "Causale e guida dei documenti di apertura: controllare la proposta"
boolean focusrectangle = false
end type

type dw_mappa from datawindow within w_riporto_saldi
integer x = 41
integer y = 1524
integer width = 3570
integer height = 420
integer taborder = 50
string dataobject = "d_riporto_mappa"
boolean vscrollbar = true
borderstyle borderstyle = stylelowered!
end type

type mle_avvisi from multilineedit within w_riporto_saldi
integer x = 41
integer y = 1976
integer width = 3570
integer height = 420
integer taborder = 60
integer textsize = -9
integer weight = 400
fontcharset fontcharset = ansi!
fontpitch fontpitch = variable!
fontfamily fontfamily = swiss!
string facename = "Segoe UI"
long textcolor = 33554432
long backcolor = 16777215
boolean vscrollbar = true
boolean displayonly = true
borderstyle borderstyle = stylelowered!
end type

type cb_excel from commandbutton within w_riporto_saldi
integer x = 41
integer y = 2432
integer width = 420
integer height = 100
integer taborder = 70
integer textsize = -9
integer weight = 400
fontcharset fontcharset = ansi!
fontpitch fontpitch = variable!
fontfamily fontfamily = swiss!
string facename = "Segoe UI"
boolean enabled = false
string text = "Salva in Excel"
end type

event clicked;string ls_path, ls_file

if getfilesavename("Salva i saldi", ls_path, ls_file, "xlsx", "Excel (*.xlsx),*.xlsx") = 1 then
	if dw_saldi.saveas(ls_path, XLSX!, true) <> 1 then messagebox("Errore!", "File non salvato: " + ls_path)
end if
end event

type cb_riporta from commandbutton within w_riporto_saldi
integer x = 2674
integer y = 2432
integer width = 937
integer height = 100
integer taborder = 90
integer textsize = -9
integer weight = 700
fontcharset fontcharset = ansi!
fontpitch fontpitch = variable!
fontfamily fontfamily = swiss!
string facename = "Segoe UI"
boolean enabled = false
string text = "Crea le aperture"
end type

event clicked;long ll_i, ll_medi, ll_n
decimal ldc_saldo

if f_sola_consultazione(true) then return
dw_saldi.accepttext()
dw_mappa.accepttext()
for ll_i = 1 to dw_saldi.rowcount()
	if dw_saldi.getitemstring(ll_i, "riporta") = "S" then
		ll_n ++
		ldc_saldo = abs(dw_saldi.getitemdecimal(ll_i, "saldo"))
		if ldc_saldo < 1 then ll_medi ++
	end if
next
if ll_n = 0 then
	messagebox("Riporto saldi", "Nessun saldo da riportare.")
	return
end if
if ll_medi > 0 then
	if messagebox("Riporto saldi", string(ll_medi) + " saldi sono sotto 1 grammo (in arancione). Riportarli?", question!, yesno!, 2) = 2 then
		for ll_i = 1 to dw_saldi.rowcount()
			if abs(dw_saldi.getitemdecimal(ll_i, "saldo")) < 1 then dw_saldi.setitem(ll_i, "riporta", "N")
		next
		ll_n -= ll_medi
		if ll_n <= 0 then return
	end if
end if
if messagebox("Riporto saldi", "Creare le aperture al " + string(in_riporto.id_ap, "dd/mm/yyyy") + " per " + string(ll_n) + " saldi?~r~n~r~n" + &
	"La data di inizio saldi passa al " + string(in_riporto.id_ap, "dd/mm/yyyy") + ". I documenti fino al " + &
	string(in_riporto.id_a, "dd/mm/yyyy") + " devono essere finiti.~r~nFare prima una copia del database.", question!, yesno!, 2) <> 1 then return
setpointer(hourglass!)
if in_riporto.of_esegui() <> 1 then
	wf_fascia("Non eseguito", 14079999)
	messagebox("Riporto non eseguito", in_riporto.is_err, StopSign!)
	return
end if
cb_riporta.enabled = false
cb_annulla.enabled = true
wf_fascia("Riporto eseguito", 13434828)
mle_avvisi.text = "FATTO: " + string(in_riporto.il_documenti) + " documenti e " + string(in_riporto.il_righe) + &
	" righe di apertura, " + string(in_riporto.il_scarichi) + " scarichi spostati sulle partite riaperte. I saldi riportati tornano.~r~n" + in_riporto.of_avvisi(0)
messagebox("Riporto saldi", "Riporto eseguito: " + string(in_riporto.il_documenti) + " documenti di apertura. I saldi tornano." )
end event

type cb_annulla from commandbutton within w_riporto_saldi
integer x = 2208
integer y = 2432
integer width = 430
integer height = 100
integer taborder = 80
integer textsize = -9
integer weight = 400
fontcharset fontcharset = ansi!
fontpitch fontpitch = variable!
fontfamily fontfamily = swiss!
string facename = "Segoe UI"
boolean enabled = false
string text = "Annulla riporto"
end type

event clicked;if f_sola_consultazione(true) then return
if messagebox("Annulla riporto", "Cancellare i documenti di apertura al " + string(in_riporto.id_ap, "dd/mm/yyyy") + &
	" creati dal riporto e rimettere la data di inizio saldi di prima?", question!, yesno!, 2) <> 1 then return
setpointer(hourglass!)
if in_riporto.of_annulla(in_riporto.id_ap) <> 1 then
	messagebox("Annullamento non eseguito", in_riporto.is_err, StopSign!)
	return
end if
wf_leggi(false)
end event

type st_h_doc from statictext within w_riporto_saldi
integer x = 41
integer y = 24
integer width = 1900
integer height = 100
integer textsize = -10
integer weight = 700
fontcharset fontcharset = ansi!
fontpitch fontpitch = variable!
fontfamily fontfamily = swiss!
string facename = "Segoe UI"
long textcolor = 33554432
long backcolor = 16771798
alignment alignment = left!
boolean focusrectangle = false
end type

type st_h_stato from statictext within w_riporto_saldi
integer x = 1941
integer y = 24
integer width = 1020
integer height = 100
integer textsize = -10
integer weight = 400
fontcharset fontcharset = ansi!
fontpitch fontpitch = variable!
fontfamily fontfamily = swiss!
string facename = "Segoe UI"
long textcolor = 33554432
long backcolor = 16771798
alignment alignment = center!
boolean focusrectangle = false
end type

type st_h_tot from statictext within w_riporto_saldi
integer x = 2961
integer y = 24
integer width = 650
integer height = 100
integer textsize = -10
integer weight = 700
fontcharset fontcharset = ansi!
fontpitch fontpitch = variable!
fontfamily fontfamily = swiss!
string facename = "Segoe UI"
long textcolor = 33554432
long backcolor = 16771798
alignment alignment = right!
boolean focusrectangle = false
end type

