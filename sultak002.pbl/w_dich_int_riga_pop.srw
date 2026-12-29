forward
global type w_dich_int_riga_pop from w_base
end type
type st_info from statictext within w_dich_int_riga_pop
end type
type ddlb_dich from dropdownlistbox within w_dich_int_riga_pop
end type
type cbx_scadute from checkbox within w_dich_int_riga_pop
end type
type st_avviso from statictext within w_dich_int_riga_pop
end type
type cb_salva from commandbutton within w_dich_int_riga_pop
end type
type cb_annulla from commandbutton within w_dich_int_riga_pop
end type
end forward

global type w_dich_int_riga_pop from w_base
integer width = 2450
integer height = 850
string title = "Dichiarazione d'intento della riga"
boolean minbox = false
boolean maxbox = false
boolean resizable = false
windowtype windowtype = response!
long backcolor = 16777215
boolean center = true
st_info st_info
ddlb_dich ddlb_dich
cbx_scadute cbx_scadute
st_avviso st_avviso
cb_salva cb_salva
cb_annulla cb_annulla
end type
global w_dich_int_riga_pop w_dich_int_riga_pop

type variables
//20261228 dichiarazione d'intento diversa per una singola riga. Riceve l'id della riga (message.doubleparm).
//Si salva in rdoc.id_dich_intento: vuoto = quella normale del cliente. La legge f_crea_fat_e.
long il_id_riga, il_id_cliente, il_id_scelta
long il_id_dich[]
date id_data_doc
end variables

forward prototypes
public subroutine wf_carica ()
end prototypes

public subroutine wf_carica ();//riempie la tendina: la prima voce e' quella normale, poi le dichiarazioni del cliente (valide alla data del documento o tutte)
long ll_vuoto[], ll_id, ll_voce, ll_sel
string ls_prot
date ld_pres, ld_dal, ld_fino, ld_max, ld_min

ddlb_dich.reset()
il_id_dich = ll_vuoto
ddlb_dich.additem("(quella normale del cliente)")
il_id_dich[1] = 0
ll_sel = 1
ld_max = id_data_doc
ld_min = id_data_doc
if cbx_scadute.checked then
	ld_max = date("2999-12-31")
	ld_min = date("1900-01-01")
end if

declare c_dich cursor for
	select id_dich_intento, num_prot_ae, data_pres_ae, inizio, fine
	from dba.dich_intento
	where id_conto = :il_id_cliente
	and num_prot_ae > ' '
	and ((inizio <= :ld_max and fine >= :ld_min) or id_dich_intento = :il_id_scelta)
	order by inizio desc, id_dich_intento desc;
open c_dich;
if sqlca.sqlcode < 0 then
	messagebox("Dichiarazione d'intento", "Lettura delle dichiarazioni non riuscita: " + sqlca.sqlerrtext, StopSign!)
	return
end if
do while true
	setnull(ll_id)
	setnull(ls_prot)
	setnull(ld_pres)
	setnull(ld_dal)
	setnull(ld_fino)
	fetch c_dich into :ll_id, :ls_prot, :ld_pres, :ld_dal, :ld_fino;
	if sqlca.sqlcode <> 0 then exit
	ls_prot = trim(ls_prot)
	if not isnull(ld_pres) then ls_prot += " del " + string(ld_pres, "dd/mm/yyyy")
	if not isnull(ld_dal) and not isnull(ld_fino) then ls_prot += "   (valida " + string(ld_dal, "dd/mm/yyyy") + " - " + string(ld_fino, "dd/mm/yyyy") + ")"
	ddlb_dich.additem(ls_prot)
	ll_voce = upperbound(il_id_dich) + 1
	il_id_dich[ll_voce] = ll_id
	if ll_id = il_id_scelta then ll_sel = ll_voce
loop
close c_dich;
ddlb_dich.selectitem(ll_sel)
end subroutine

on w_dich_int_riga_pop.create
int iCurrent
call super::create
this.st_info=create st_info
this.ddlb_dich=create ddlb_dich
this.cbx_scadute=create cbx_scadute
this.st_avviso=create st_avviso
this.cb_salva=create cb_salva
this.cb_annulla=create cb_annulla
iCurrent=UpperBound(this.Control)
this.Control[iCurrent+1]=this.st_info
this.Control[iCurrent+2]=this.ddlb_dich
this.Control[iCurrent+3]=this.cbx_scadute
this.Control[iCurrent+4]=this.st_avviso
this.Control[iCurrent+5]=this.cb_salva
this.Control[iCurrent+6]=this.cb_annulla
end on

on w_dich_int_riga_pop.destroy
call super::destroy
destroy(this.st_info)
destroy(this.ddlb_dich)
destroy(this.cbx_scadute)
destroy(this.st_avviso)
destroy(this.cb_salva)
destroy(this.cb_annulla)
end on

event open;call super::open;long ll_conta, ll_num_riga
string ls_cliente, ls_natura, ls_num_doc
datetime ldt_doc

this.title = "Dichiarazione d'intento della riga"
il_id_riga = message.doubleparm
if isnull(il_id_riga) or il_id_riga <= 0 then
	messagebox("Dichiarazione d'intento", "Prima va salvata la riga del documento.", Exclamation!)
	close(this)
	return
end if

select count(*) into :ll_conta
from sys.syscolumn c, sys.systable t
where c.table_id = t.table_id and t.table_name = 'rdoc' and c.column_name = 'id_dich_intento';
if sqlca.sqlcode < 0 or isnull(ll_conta) or ll_conta = 0 then
	messagebox("Dichiarazione d'intento", "Manca la colonna id_dich_intento in rdoc: eseguire lo script 26_12.", StopSign!)
	close(this)
	return
end if

select s.conto_id, a.ana_rag_sociale, string(d.doc_numero), d.doc_data, r.rdoc_numero, t.natura
into :il_id_cliente, :ls_cliente, :ls_num_doc, :ldt_doc, :ll_num_riga, :ls_natura
from dba.rdoc r
join dba.doc d on d.doc_id = r.rdoc_doc_id
join dba.conto s on s.conto_id = d.doc_conto_id
join dba.ana a on a.ana_id = s.ana_id
left outer join dba.iva t on t.iva_id = r.iva_id
where r.rdoc_id = :il_id_riga;
if sqlca.sqlcode <> 0 then
	messagebox("Dichiarazione d'intento", "Riga del documento non trovata.", StopSign!)
	close(this)
	return
end if
id_data_doc = date(ldt_doc)

il_id_scelta = 0
select id_dich_intento into :il_id_scelta from dba.rdoc where rdoc_id = :il_id_riga;
if isnull(il_id_scelta) then il_id_scelta = 0

if isnull(ls_cliente) then ls_cliente = ""
if isnull(ls_num_doc) then ls_num_doc = ""
if isnull(ll_num_riga) then ll_num_riga = 0
st_info.text = ls_cliente + "~r~nDocumento " + ls_num_doc + " del " + string(id_data_doc, "dd/mm/yyyy") + ", riga " + string(ll_num_riga)
if isnull(ls_natura) then ls_natura = ""
if trim(ls_natura) = "N3.5" then
	st_avviso.text = "Questa dichiarazione va nella fattura elettronica solo su questa riga. Le altre righe tengono quella normale."
else
	st_avviso.textcolor = 255
	st_avviso.text = "Attenzione: il codice IVA della riga non ha natura N3.5, quindi nella fattura elettronica la dichiarazione NON viene scritta."
end if
wf_carica()
end event

type st_info from statictext within w_dich_int_riga_pop
integer x = 50
integer y = 40
integer width = 2320
integer height = 160
integer textsize = -9
integer weight = 700
fontcharset fontcharset = ansi!
fontpitch fontpitch = variable!
fontfamily fontfamily = swiss!
string facename = "Segoe UI"
long textcolor = 0
long backcolor = 16777215
boolean focusrectangle = false
end type

type ddlb_dich from dropdownlistbox within w_dich_int_riga_pop
integer x = 50
integer y = 230
integer width = 2320
integer height = 700
integer taborder = 10
integer textsize = -9
integer weight = 400
fontcharset fontcharset = ansi!
fontpitch fontpitch = variable!
fontfamily fontfamily = swiss!
string facename = "Segoe UI"
long textcolor = 0
boolean sorted = false
boolean vscrollbar = true
borderstyle borderstyle = stylelowered!
end type

event selectionchanged;if index > 0 and index <= upperbound(il_id_dich) then il_id_scelta = il_id_dich[index]
end event

type cbx_scadute from checkbox within w_dich_int_riga_pop
integer x = 50
integer y = 350
integer width = 1500
integer height = 80
integer taborder = 20
integer textsize = -9
integer weight = 400
fontcharset fontcharset = ansi!
fontpitch fontpitch = variable!
fontfamily fontfamily = swiss!
string facename = "Segoe UI"
long textcolor = 0
long backcolor = 16777215
string text = "Mostra anche quelle scadute (serve per le note di credito)"
end type

event clicked;wf_carica()
end event

type st_avviso from statictext within w_dich_int_riga_pop
integer x = 50
integer y = 450
integer width = 2320
integer height = 140
integer textsize = -9
integer weight = 400
fontcharset fontcharset = ansi!
fontpitch fontpitch = variable!
fontfamily fontfamily = swiss!
string facename = "Segoe UI"
long textcolor = 0
long backcolor = 16777215
boolean focusrectangle = false
end type

type cb_salva from commandbutton within w_dich_int_riga_pop
integer x = 1540
integer y = 620
integer width = 400
integer height = 100
integer taborder = 30
integer textsize = -9
integer weight = 400
fontcharset fontcharset = ansi!
fontpitch fontpitch = variable!
fontfamily fontfamily = swiss!
string facename = "Segoe UI"
string text = "Salva"
boolean default = true
end type

event clicked;long ll_id
string ls_err

if f_sola_consultazione(true) then return
setnull(ll_id)
if il_id_scelta > 0 then ll_id = il_id_scelta
update dba.rdoc set id_dich_intento = :ll_id where rdoc_id = :il_id_riga;
if sqlca.sqlcode < 0 then
	ls_err = sqlca.sqlerrtext
	if isnull(ls_err) then ls_err = ""
	rollback;
	messagebox("Dichiarazione d'intento", "Salvataggio non riuscito: " + ls_err, StopSign!)
	return
end if
commit;
close(parent)
end event

type cb_annulla from commandbutton within w_dich_int_riga_pop
integer x = 1970
integer y = 620
integer width = 400
integer height = 100
integer taborder = 40
integer textsize = -9
integer weight = 400
fontcharset fontcharset = ansi!
fontpitch fontpitch = variable!
fontfamily fontfamily = swiss!
string facename = "Segoe UI"
string text = "Annulla"
boolean cancel = true
end type

event clicked;close(parent)
end event

