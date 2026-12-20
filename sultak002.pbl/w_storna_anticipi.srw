forward
global type w_storna_anticipi from w_pop
end type
type st_info from statictext within w_storna_anticipi
end type
type st_riepilogo from statictext within w_storna_anticipi
end type
type cb_proponi from uo_commandbutton within w_storna_anticipi
end type
type cb_azzera from uo_commandbutton within w_storna_anticipi
end type
type cb_annulla from uo_commandbutton within w_storna_anticipi
end type
type cb_ok from uo_commandbutton within w_storna_anticipi
end type
end forward

global type w_storna_anticipi from w_pop
integer width = 2560
integer height = 1500
string title = "Storna anticipi (fattura di saldo)"
boolean controlmenu = false
boolean resizable = false
windowtype windowtype = response!
st_info st_info
st_riepilogo st_riepilogo
cb_proponi cb_proponi
cb_azzera cb_azzera
cb_annulla cb_annulla
cb_ok cb_ok
end type
global w_storna_anticipi w_storna_anticipi

type variables
//20261220 fattura di saldo: sceglie le fatture d'anticipo (TD02) dello stesso cliente
//da stornare con righe negative. Riceve doc_id (message.doubleparm), restituisce s_storno_anticipi.
//Imponibile della merce per aliquota = castelletto attuale del documento (comprende gli storni gia' presenti).
long il_doc_id, il_conto
date id_data_doc
long il_iva_merce[]
decimal{2} idc_imp_merce[]
end variables

forward prototypes
public subroutine wf_carica ()
public function decimal wf_merce_aliquota (long al_iva_id)
public function decimal wf_scelto_aliquota (long al_iva_id, long al_riga_esclusa)
public subroutine wf_riepilogo ()
public function decimal wf_proposta (long al_riga)
end prototypes

public subroutine wf_carica ();//carica il castelletto del documento e le fatture d'anticipo del cliente con il residuo da stornare
long ll_doc_id, ll_iva_id, ll_reg_numero, ll_riga, n
string ls_numero, ls_num_fattura
date ld_data
decimal{2} ldc_imp, ldc_aliq, ldc_stornato
decimal{4} ldc_somma

dw_1.reset()

//imponibile attuale del documento per aliquota
n=0
DECLARE c_merce CURSOR FOR
	select iva_id, civa_tot_imp
	from dba.cast_iva
	where doc_id = :il_doc_id ;
OPEN c_merce ;
do while true
	FETCH c_merce INTO :ll_iva_id, :ldc_imp ;
	if sqlca.sqlcode <> 0 then exit
	if isnull(ldc_imp) then ldc_imp = 0
	n++
	il_iva_merce[n] = ll_iva_id
	idc_imp_merce[n] = ldc_imp
loop
CLOSE c_merce ;

//fatture d'anticipo dello stesso cliente, fino alla data di questo documento
DECLARE c_ant CURSOR FOR
	select d.doc_id, d.doc_numero, d.doc_data, r.reg_numero, c.iva_id, c.civa_tot_imp, i.iva_aliquota
	from dba.doc d, dba.guida g, dba.cast_iva c, dba.iva i, dba.registro r
	where g.guida_id = d.guida_id
	and c.doc_id = d.doc_id
	and i.iva_id = c.iva_id
	and r.reg_id = d.reg_id
	and g.tipo_documento_ae = 'TD02'
	and d.doc_conto_id = :il_conto
	and d.doc_data <= :id_data_doc
	order by d.doc_data, d.doc_num_prog ;
OPEN c_ant ;
do while true
	FETCH c_ant INTO :ll_doc_id, :ls_numero, :ld_data, :ll_reg_numero, :ll_iva_id, :ldc_imp, :ldc_aliq ;
	if sqlca.sqlcode <> 0 then exit
	if isnull(ldc_imp) or ldc_imp <= 0 then continue
	//numero come lo scrive f_crea_fat_e: numero + eventuale sezionale (registro 2=B, 3=C...) + /anno
	ls_num_fattura = trim(ls_numero)
	if ll_reg_numero > 1 then ls_num_fattura = ls_num_fattura + string(CharA(64 + ll_reg_numero))
	ls_num_fattura += "/" + string(year(ld_data))
	ll_riga = dw_1.insertrow(0)
	dw_1.setitem(ll_riga, "doc_id", ll_doc_id)
	dw_1.setitem(ll_riga, "num_fattura", ls_num_fattura)
	dw_1.setitem(ll_riga, "data_doc", ld_data)
	dw_1.setitem(ll_riga, "iva_id", ll_iva_id)
	dw_1.setitem(ll_riga, "aliquota", ldc_aliq)
	dw_1.setitem(ll_riga, "imponibile", ldc_imp)
	dw_1.setitem(ll_riga, "scelto", "N")
	dw_1.setitem(ll_riga, "da_stornare", 0)
loop
CLOSE c_ant ;

//gia' stornato: righe di qualsiasi documento dello stesso cliente che citano l'anticipo (anche questo, se salvate)
for ll_riga = 1 to dw_1.rowcount()
	ls_num_fattura = dw_1.getitemstring(ll_riga, "num_fattura")
	ld_data = dw_1.getitemdate(ll_riga, "data_doc")
	ll_iva_id = dw_1.getitemnumber(ll_riga, "iva_id")
	setnull(ldc_somma)
	select sum(x.rdoc_qta * x.rdoc_pr_pezzo)
	into :ldc_somma
	from dba.rdoc x, dba.doc y
	where y.doc_id = x.rdoc_doc_id
	and y.doc_conto_id = :il_conto
	and x.num_doc_rif = :ls_num_fattura
	and x.data_doc_rif = :ld_data
	and x.iva_id = :ll_iva_id ;
	if isnull(ldc_somma) then ldc_somma = 0
	ldc_stornato = round(- ldc_somma, 2)
	ldc_imp = dw_1.getitemdecimal(ll_riga, "imponibile")
	dw_1.setitem(ll_riga, "gia_stornato", ldc_stornato)
	dw_1.setitem(ll_riga, "residuo", ldc_imp - ldc_stornato)
next

//restano solo gli anticipi con qualcosa da stornare
dw_1.setfilter("residuo > 0.004")
dw_1.filter()
if dw_1.filteredcount() > 0 then dw_1.rowsdiscard(1, dw_1.filteredcount(), filter!)
dw_1.setfilter("")
dw_1.filter()

if dw_1.rowcount() = 0 then
	st_info.text = "Non ci sono fatture d'anticipo (TD02) di questo cliente con un residuo da stornare."
end if
wf_riepilogo()
end subroutine

public function decimal wf_merce_aliquota (long al_iva_id);//imponibile attuale del documento per l aliquota (0 se l aliquota non c'e')
integer i
for i = 1 to upperbound(il_iva_merce)
	if il_iva_merce[i] = al_iva_id then return idc_imp_merce[i]
next
return 0
end function

public function decimal wf_scelto_aliquota (long al_iva_id, long al_riga_esclusa);//somma degli importi scelti per l aliquota, esclusa una riga (0 = nessuna esclusa)
long i
decimal{2} ldc_tot, ldc_val
ldc_tot = 0
for i = 1 to dw_1.rowcount()
	if i = al_riga_esclusa then continue
	if dw_1.getitemnumber(i, "iva_id") <> al_iva_id then continue
	if dw_1.getitemstring(i, "scelto") <> "S" then continue
	ldc_val = dw_1.getitemdecimal(i, "da_stornare")
	if isnull(ldc_val) then ldc_val = 0
	ldc_tot += ldc_val
next
return ldc_tot
end function

public function decimal wf_proposta (long al_riga);//importo proposto per la riga: il residuo dell anticipo, ma non oltre l imponibile
//della merce ancora scoperto (cosi' la fattura di saldo arriva a zero, mai sotto)
long ll_iva_id
decimal{2} ldc_residuo, ldc_scoperto
ll_iva_id = dw_1.getitemnumber(al_riga, "iva_id")
ldc_residuo = dw_1.getitemdecimal(al_riga, "residuo")
ldc_scoperto = wf_merce_aliquota(ll_iva_id) - wf_scelto_aliquota(ll_iva_id, al_riga)
if ldc_scoperto <= 0 then return 0
if ldc_residuo < ldc_scoperto then return ldc_residuo
return ldc_scoperto
end function

public subroutine wf_riepilogo ();//per ogni aliquota: merce, storni scelti, imponibile che restera' in fattura
integer i
string ls_testo, ls_aliq
decimal{2} ldc_scelto, ldc_resta
decimal ldc_aliquota
long ll_iva_id

ls_testo = ""
for i = 1 to upperbound(il_iva_merce)
	ll_iva_id = il_iva_merce[i]
	setnull(ldc_aliquota)
	select iva_aliquota into :ldc_aliquota from dba.iva where iva_id = :ll_iva_id ;
	if isnull(ldc_aliquota) then
		ls_aliq = "IVA " + string(ll_iva_id)
	else
		ls_aliq = "IVA " + string(ldc_aliquota, "#,##0.##") + "%"
	end if
	ldc_scelto = wf_scelto_aliquota(ll_iva_id, 0)
	ldc_resta = idc_imp_merce[i] - ldc_scelto
	if ls_testo > "" then ls_testo += "~r~n"
	ls_testo += ls_aliq + ":  imponibile attuale " + string(idc_imp_merce[i], "#,##0.00") + &
		"  -  storni scelti " + string(ldc_scelto, "#,##0.00") + &
		"  =  resta in fattura " + string(ldc_resta, "#,##0.00")
	if ldc_resta < 0 then ls_testo += "   <-- NEGATIVO: ridurre gli storni"
next
if ls_testo = "" then ls_testo = "Il documento non ha ancora un castelletto IVA: inserire e salvare prima le righe della merce."
st_riepilogo.text = ls_testo
end subroutine

on w_storna_anticipi.create
int iCurrent
call super::create
this.st_info=create st_info
this.st_riepilogo=create st_riepilogo
this.cb_proponi=create cb_proponi
this.cb_azzera=create cb_azzera
this.cb_annulla=create cb_annulla
this.cb_ok=create cb_ok
iCurrent=UpperBound(this.Control)
this.Control[iCurrent+1]=this.st_info
this.Control[iCurrent+2]=this.st_riepilogo
this.Control[iCurrent+3]=this.cb_proponi
this.Control[iCurrent+4]=this.cb_azzera
this.Control[iCurrent+5]=this.cb_annulla
this.Control[iCurrent+6]=this.cb_ok
end on

on w_storna_anticipi.destroy
call super::destroy
destroy(this.st_info)
destroy(this.st_riepilogo)
destroy(this.cb_proponi)
destroy(this.cb_azzera)
destroy(this.cb_annulla)
destroy(this.cb_ok)
end on

event open;call super::open;this.title = "Storna anticipi (fattura di saldo)" //w_base mette il nome della classe
il_doc_id = long(message.doubleparm)
setnull(il_conto)
setnull(id_data_doc)
select doc_conto_id, doc_data
into :il_conto, :id_data_doc
from dba.doc
where doc_id = :il_doc_id ;
if isnull(il_conto) or isnull(id_data_doc) then
	messagebox("Attenzione!", "Documento non trovato: salvarlo prima di stornare gli anticipi.")
	cb_ok.enabled = false
	cb_proponi.enabled = false
	return
end if
wf_carica()
end event

type dw_1 from w_pop`dw_1 within w_storna_anticipi
integer x = 37
integer y = 180
integer width = 2464
integer height = 760
string dataobject = "d_storna_anticipi_ext"
boolean vscrollbar = true
end type

event dw_1::itemchanged;call super::itemchanged;decimal{2} ldc_val, ldc_residuo

choose case string(dwo.name)
	case "scelto"
		if data = "S" then
			ldc_val = wf_proposta(row)
			if ldc_val <= 0 then
				messagebox("Attenzione!", "L'imponibile della merce per questa aliquota e' gia' tutto coperto dagli storni scelti." + &
					"~r~nSe serve, scrivere l'importo a mano in 'Da stornare ora'.")
			end if
			setitem(row, "da_stornare", ldc_val)
		else
			setitem(row, "da_stornare", 0)
		end if
	case "da_stornare"
		ldc_val = dec(data)
		if isnull(ldc_val) then ldc_val = 0
		ldc_residuo = getitemdecimal(row, "residuo")
		if ldc_val < 0 then
			messagebox("Attenzione!", "L'importo da stornare non puo' essere negativo: si scrive positivo, la riga in fattura sara' negativa.")
			return 1
		end if
		if ldc_val > ldc_residuo then
			messagebox("Attenzione!", "L'importo supera il residuo dell'anticipo (" + string(ldc_residuo, "#,##0.00") + ").")
			return 1
		end if
		if ldc_val > 0 then
			setitem(row, "scelto", "S")
		else
			setitem(row, "scelto", "N")
		end if
end choose
post wf_riepilogo()
end event

type st_info from statictext within w_storna_anticipi
integer x = 37
integer y = 24
integer width = 2464
integer height = 140
integer textsize = -9
integer weight = 400
fontcharset fontcharset = ansi!
fontpitch fontpitch = variable!
fontfamily fontfamily = swiss!
string facename = "Segoe UI"
long textcolor = 33554432
long backcolor = 67108864
string text = "Spuntare gli anticipi da stornare: l'importo proposto e' il residuo dell'anticipo, ma non oltre l'imponibile della merce ancora scoperto (cosi' la fattura arriva a zero). Si puo' correggere a mano per uno storno parziale."
end type

type st_riepilogo from statictext within w_storna_anticipi
integer x = 37
integer y = 960
integer width = 2464
integer height = 200
integer textsize = -9
integer weight = 700
fontcharset fontcharset = ansi!
fontpitch fontpitch = variable!
fontfamily fontfamily = swiss!
string facename = "Segoe UI"
long textcolor = 33554432
long backcolor = 67108864
string text = ""
end type

type cb_proponi from uo_commandbutton within w_storna_anticipi
string tag = "Spunta gli anticipi dal piu' vecchio finche' la merce non e' coperta: la fattura va a zero se gli anticipi bastano."
integer x = 37
integer y = 1200
integer width = 640
integer height = 96
integer taborder = 20
integer textsize = -8
string text = "Proponi fino a zero"
end type

event clicked;long i
decimal{2} ldc_val

for i = 1 to dw_1.rowcount()
	dw_1.setitem(i, "scelto", "N")
	dw_1.setitem(i, "da_stornare", 0)
next
//gli anticipi sono gia' in ordine di data: si consuma dal piu' vecchio
for i = 1 to dw_1.rowcount()
	ldc_val = wf_proposta(i)
	if ldc_val > 0 then
		dw_1.setitem(i, "scelto", "S")
		dw_1.setitem(i, "da_stornare", ldc_val)
	end if
next
wf_riepilogo()
end event

type cb_azzera from uo_commandbutton within w_storna_anticipi
string tag = "Toglie tutte le spunte."
integer x = 704
integer y = 1200
integer width = 302
integer height = 96
integer taborder = 30
integer textsize = -8
string text = "Azzera"
end type

event clicked;long i
for i = 1 to dw_1.rowcount()
	dw_1.setitem(i, "scelto", "N")
	dw_1.setitem(i, "da_stornare", 0)
next
wf_riepilogo()
end event

type cb_annulla from uo_commandbutton within w_storna_anticipi
string tag = "Chiude senza inserire righe."
integer x = 1897
integer y = 1200
integer width = 270
integer height = 96
integer taborder = 50
integer textsize = -8
string text = "Annulla"
end type

event clicked;s_storno_anticipi lstr
lstr.n = 0
closewithreturn(parent, lstr)
end event

type cb_ok from uo_commandbutton within w_storna_anticipi
string tag = "Inserisce nel documento una riga negativa per ogni anticipo spuntato."
integer x = 2199
integer y = 1200
integer width = 302
integer height = 96
integer taborder = 40
integer textsize = -8
string text = "Ok"
end type

event clicked;s_storno_anticipi lstr
long i, ll_iva_id
integer k
decimal{2} ldc_val, ldc_residuo, ldc_imponibile, ldc_gia, ldc_resta
string ls_des

if dw_1.accepttext() <> 1 then return

//nessuna aliquota puo' andare sotto zero
for k = 1 to upperbound(il_iva_merce)
	if idc_imp_merce[k] - wf_scelto_aliquota(il_iva_merce[k], 0) < 0 then
		messagebox("Attenzione!", "Con questi storni l'imponibile di un'aliquota diventa negativo: ridurre gli importi.")
		return
	end if
next
//storni su un'aliquota che la merce non ha
for i = 1 to dw_1.rowcount()
	if dw_1.getitemstring(i, "scelto") <> "S" then continue
	ll_iva_id = dw_1.getitemnumber(i, "iva_id")
	if wf_merce_aliquota(ll_iva_id) <= 0 then
		messagebox("Attenzione!", "L'anticipo " + dw_1.getitemstring(i, "num_fattura") + &
			" ha un'aliquota IVA che nella merce di questo documento non c'e': non si puo' stornare qui.")
		return
	end if
next

lstr.n = 0
for i = 1 to dw_1.rowcount()
	if dw_1.getitemstring(i, "scelto") <> "S" then continue
	ldc_val = dw_1.getitemdecimal(i, "da_stornare")
	if isnull(ldc_val) or ldc_val <= 0 then continue
	ldc_residuo = dw_1.getitemdecimal(i, "residuo")
	ldc_imponibile = dw_1.getitemdecimal(i, "imponibile")
	ldc_gia = dw_1.getitemdecimal(i, "gia_stornato")
	ldc_resta = ldc_residuo - ldc_val
	//descrizione: intero solo se l'anticipo si chiude tutto in questa riga
	if ldc_gia = 0 and ldc_val = ldc_imponibile then
		ls_des = "Storno anticipo fattura n. "
	else
		ls_des = "Storno parziale anticipo fattura n. "
	end if
	ls_des += dw_1.getitemstring(i, "num_fattura") + " del " + string(dw_1.getitemdate(i, "data_doc"), "dd/mm/yyyy")
	if ldc_resta > 0 then
		ls_des += " - residuo da stornare EUR " + string(ldc_resta, "#,##0.00") + " + IVA"
	end if
	lstr.n++
	lstr.iva_id[lstr.n] = dw_1.getitemnumber(i, "iva_id")
	lstr.importo[lstr.n] = ldc_val
	lstr.num_doc[lstr.n] = dw_1.getitemstring(i, "num_fattura")
	lstr.data_doc[lstr.n] = dw_1.getitemdate(i, "data_doc")
	lstr.descrizione[lstr.n] = ls_des
next

if lstr.n = 0 then
	messagebox("Attenzione!", "Nessun anticipo spuntato con un importo da stornare.")
	return
end if
closewithreturn(parent, lstr)
end event

