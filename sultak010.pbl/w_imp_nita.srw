forward
global type w_imp_nita from w_base
end type
type cb_apri from commandbutton within w_imp_nita
end type
type cb_importa from commandbutton within w_imp_nita
end type
type cb_pulisci from commandbutton within w_imp_nita
end type
type cb_chiudi from commandbutton within w_imp_nita
end type
type st_fascia from statictext within w_imp_nita
end type
type st_mittente from statictext within w_imp_nita
end type
type st_documento from statictext within w_imp_nita
end type
type st_stato from statictext within w_imp_nita
end type
type dw_3 from udw_001 within w_imp_nita
end type
type dw_righe from udw_001 within w_imp_nita
end type
type dw_1 from udw_001 within w_imp_nita
end type
type dw_2 from udw_001 within w_imp_nita
end type
type dw_4 from udw_001 within w_imp_nita
end type
type dw_5 from udw_001 within w_imp_nita
end type
type dw_6 from udw_001 within w_imp_nita
end type
type dw_7 from udw_001 within w_imp_nita
end type
end forward

global type w_imp_nita from w_base
integer width = 5600
integer height = 2700
string title = "Importa documento Silverdreams (.nita)"
long backcolor = 16777215
cb_apri cb_apri
cb_importa cb_importa
cb_pulisci cb_pulisci
cb_chiudi cb_chiudi
st_fascia st_fascia
st_mittente st_mittente
st_documento st_documento
st_stato st_stato
dw_3 dw_3
dw_righe dw_righe
dw_1 dw_1
dw_2 dw_2
dw_4 dw_4
dw_5 dw_5
dw_6 dw_6
dw_7 dw_7
end type
global w_imp_nita w_imp_nita

type variables
//20261201 importazione del documento .nita (JSON, formato nita-doc v1) mandato da Nitatron (Silverdreams).
//Sostituisce i txt Doc_/Riga_/Art_ di w_imp_dati_nita (che resta per i file vecchi).
//dw_5 ds_documento_2016, dw_6 ds_riga_documento_2016, dw_4 ds_articolo_2016: contenitori con le colonne di
//Nitatron (chiave JSON = nome colonna); dw_1 d_doc_imp, dw_2 d_rigadoc_imp, dw_7 d_art_imp: salvataggio in Sultak.
//Articoli: art_codice = id_articolo di Silverdreams; se non c e, art_codice = codice articolo di Silverdreams;
//se non c e nemmeno quello si crea con art_codice = id_articolo.
string is_file
string is_piva_mitt, is_rag_soc_mitt
boolean ib_letto, ib_importato
boolean ib_prezzi_file = true
//per ogni riga di dw_6
string is_bol[], is_cod_art[], is_um[], is_metallo[]
decimal idc_titolo[]
long il_art_sultak[]		//art_id trovato (0 = da creare)
end variables

forward prototypes
public function long wf_json_figlio (jsonparser ajp, long al_padre, string as_chiave)
public subroutine wf_json_in_dw (jsonparser ajp, long al_oggetto, datawindow adw, long al_riga)
public function string wf_json_stringa (jsonparser ajp, long al_padre, string as_chiave)
public function integer wf_leggi_nita (string as_file)
public function long wf_trova_conto (string as_piva)
public function long wf_trova_art (long al_id_art_mitt, string as_cod_mitt)
public function long wf_trova_titolo (string as_metallo, decimal adc_titolo)
public function long wf_trova_um (string as_um, ref string as_um_tipo)
public subroutine wf_controlla_righe ()
public subroutine wf_pulisci ()
end prototypes

public function long wf_json_figlio (jsonparser ajp, long al_padre, string as_chiave);//handle del figlio as_chiave di al_padre, 0 se non c'e' (senza errori se la chiave manca)
//copiata da Nitatron w_new_imp_doc_e_righe
long ll_i, ll_n

if al_padre <= 0 then return 0
ll_n = ajp.GetChildCount(al_padre)
for ll_i = 1 to ll_n
	if lower(ajp.GetChildKey(al_padre, ll_i)) = lower(as_chiave) then
		return ajp.GetChildItem(al_padre, ll_i)
	end if
next
return 0
end function

public subroutine wf_json_in_dw (jsonparser ajp, long al_oggetto, datawindow adw, long al_riga);//copia nella riga al_riga di adw i valori dell oggetto JSON al_oggetto, abbinando CHIAVE = NOME COLONNA.
//Le chiavi che la dw non ha sono ignorate, le colonne che il file non ha restano come sono.
//copiata da Nitatron w_new_imp_doc_e_righe
long ll_i, ll_n, ll_item
string ls_chiave, ls_tipo, ls_val
double ldbl_val
boolean lb_numero, lb_nullo
JsonItemType le_tipo
date ld_data
time lt_ora

if al_oggetto <= 0 or al_riga <= 0 then return
ll_n = ajp.GetChildCount(al_oggetto)
for ll_i = 1 to ll_n
	ls_chiave = ajp.GetChildKey(al_oggetto, ll_i)
	ls_tipo = lower(adw.Describe(ls_chiave + ".coltype"))
	if ls_tipo = "!" or ls_tipo = "?" or ls_tipo = "" then continue
	ll_item = ajp.GetChildItem(al_oggetto, ll_i)
	le_tipo = ajp.GetItemType(ll_item)
	lb_numero = false
	lb_nullo = false
	ls_val = ""
	choose case le_tipo
		case JsonStringItem!
			ls_val = ajp.GetItemString(ll_item)
		case JsonNumberItem!
			ldbl_val = ajp.GetItemNumber(ll_item)
			lb_numero = true
		case JsonNullItem!
			lb_nullo = true
		case else
			continue
	end choose
	if lb_nullo then continue	//la riga nuova e' gia' vuota
	choose case left(ls_tipo, 4)
		case "char"
			if lb_numero then ls_val = string(ldbl_val)
			adw.SetItem(al_riga, ls_chiave, ls_val)
		case "long", "ulon", "int", "inte"
			if lb_numero then
				adw.SetItem(al_riga, ls_chiave, long(ldbl_val))
			else
				adw.SetItem(al_riga, ls_chiave, long(ls_val))
			end if
		case "deci", "numb", "real"
			if lb_numero then
				adw.SetItem(al_riga, ls_chiave, round(dec(ldbl_val), 6))
			else
				adw.SetItem(al_riga, ls_chiave, dec(ls_val))
			end if
		case "date"
			if left(ls_tipo, 8) = "datetime" then
				ld_data = date(left(ls_val, 10))
				lt_ora = time(mid(ls_val, 12, 8))
				adw.SetItem(al_riga, ls_chiave, datetime(ld_data, lt_ora))
			else
				adw.SetItem(al_riga, ls_chiave, date(left(ls_val, 10)))
			end if
		case "time"
			if left(ls_tipo, 9) = "timestamp" then
				ld_data = date(left(ls_val, 10))
				lt_ora = time(mid(ls_val, 12, 8))
				adw.SetItem(al_riga, ls_chiave, datetime(ld_data, lt_ora))
			else
				adw.SetItem(al_riga, ls_chiave, time(ls_val))
			end if
	end choose
next
end subroutine

public function string wf_json_stringa (jsonparser ajp, long al_padre, string as_chiave);//valore di as_chiave come testo ("" se manca o e' null) - copiata da Nitatron
long ll_item
string ls_val

ll_item = wf_json_figlio(ajp, al_padre, as_chiave)
if ll_item <= 0 then return ""
choose case ajp.GetItemType(ll_item)
	case JsonStringItem!
		ls_val = ajp.GetItemString(ll_item)
	case JsonNumberItem!
		ls_val = string(ajp.GetItemNumber(ll_item))
	case JsonBooleanItem!
		if ajp.GetItemBoolean(ll_item) then ls_val = "true" else ls_val = "false"
	case else
		ls_val = ""
end choose
if isnull(ls_val) then ls_val = ""
return ls_val
end function

public function integer wf_leggi_nita (string as_file);//legge il file .nita: testata in dw_5, righe in dw_6, articoli in dw_4, poi la griglia dw_righe.
//1 = letto, -1 = errore (gia' detto all utente)
JsonParser ljp
string ls_err, ls_formato, ls_ver, ls_bol, ls_des, ls_num, ls_data, ls_tit, ls_rag
long ll_root, ll_int, ll_mitt, ll_doc, ll_righe, ll_art, ll_item, ll_n, ll_i, ll_riga, ll_r, ll_conto
integer li_pos
decimal ldc_peso, ldc_bol

ljp = create JsonParser
ls_err = ljp.LoadFile(as_file)
if len(ls_err) > 0 then
	messagebox("Attenzione!", "Il file non si legge:~r~n" + as_file + "~r~n" + ls_err)
	destroy ljp
	return -1
end if
ll_root = ljp.GetRootItem()
ll_int = wf_json_figlio(ljp, ll_root, "intestazione")
ls_formato = wf_json_stringa(ljp, ll_int, "formato")
if ls_formato <> "nita-doc" then
	messagebox("Attenzione!", "Il file non e' un documento .nita (formato: '" + ls_formato + "').")
	destroy ljp
	return -1
end if
ls_ver = wf_json_stringa(ljp, ll_int, "versione")
if dec(ls_ver) > 1 then
	messagebox("Attenzione!", "Il file e' della versione " + ls_ver + ", questo programma legge fino alla 1: aggiornare il programma. Provo lo stesso a leggerlo.")
end if
ll_mitt = wf_json_figlio(ljp, ll_int, "mittente")
is_piva_mitt = trim(wf_json_stringa(ljp, ll_mitt, "partita_iva"))
is_rag_soc_mitt = trim(wf_json_stringa(ljp, ll_mitt, "ragione_sociale"))
ib_prezzi_file = (lower(wf_json_stringa(ljp, ll_int, "prezzi")) <> "false")

//testata
ll_doc = wf_json_figlio(ljp, ll_root, "documento")
if ll_doc <= 0 then
	messagebox("Attenzione!", "Nel file manca la testata del documento.")
	destroy ljp
	return -1
end if
dw_5.reset()
dw_5.insertrow(0)
wf_json_in_dw(ljp, ll_doc, dw_5, 1)

//righe
dw_6.reset()
dw_righe.reset()
ll_righe = wf_json_figlio(ljp, ll_root, "righe")
ll_n = 0
if ll_righe > 0 then ll_n = ljp.GetChildCount(ll_righe)
for ll_i = 1 to ll_n
	ll_item = ljp.GetChildItem(ll_righe, ll_i)
	ll_riga = dw_6.insertrow(0)
	wf_json_in_dw(ljp, ll_item, dw_6, ll_riga)
	ls_bol = trim(wf_json_stringa(ljp, ll_item, "bollettina"))
	if ls_bol = "" then
		//file senza la chiave: la bollettina e' in provv_imp_carea come nei txt
		ldc_bol = dw_6.getitemdecimal(ll_riga, "provv_imp_carea")
		if not isnull(ldc_bol) then
			if ldc_bol > 0 then ls_bol = string(long(ldc_bol), "0000000")
		end if
	end if
	is_bol[ll_riga] = ls_bol
	is_cod_art[ll_riga] = trim(wf_json_stringa(ljp, ll_item, "codice_articolo"))
	is_um[ll_riga] = trim(wf_json_stringa(ljp, ll_item, "unita_misura"))
	is_metallo[ll_riga] = trim(wf_json_stringa(ljp, ll_item, "metallo"))
	ls_tit = wf_json_stringa(ljp, ll_item, "titolo")
	if ls_tit = "" then
		idc_titolo[ll_riga] = -1
	else
		idc_titolo[ll_riga] = dec(ls_tit)
	end if
	il_art_sultak[ll_riga] = 0
	//griglia a video
	ll_r = dw_righe.insertrow(0)
	dw_righe.setitem(ll_r, "riga_dw6", ll_riga)
	dw_righe.setitem(ll_r, "num_riga", dw_6.getitemnumber(ll_riga, "num_riga"))
	dw_righe.setitem(ll_r, "bollettina", ls_bol)
	dw_righe.setitem(ll_r, "id_art_mitt", dw_6.getitemnumber(ll_riga, "id_articolo"))
	dw_righe.setitem(ll_r, "cod_art_mitt", is_cod_art[ll_riga])
	ls_des = dw_6.getitemstring(ll_riga, "descrizione")
	if isnull(ls_des) then ls_des = ""
	//i txt vecchi aggiungevano ::metallo titolo e ;;um alla descrizione
	li_pos = pos(ls_des, "::")
	if li_pos > 0 then ls_des = left(ls_des, li_pos - 1)
	li_pos = pos(ls_des, ";;")
	if li_pos > 0 then ls_des = left(ls_des, li_pos - 1)
	dw_righe.setitem(ll_r, "descrizione", ls_des)
	dw_righe.setitem(ll_r, "um", is_um[ll_riga])
	if idc_titolo[ll_riga] >= 0 then
		dw_righe.setitem(ll_r, "titolo", is_metallo[ll_riga] + " " + string(idc_titolo[ll_riga], "#,##0.00"))
	else
		dw_righe.setitem(ll_r, "titolo", is_metallo[ll_riga])
	end if
	dw_righe.setitem(ll_r, "quantita", dw_6.getitemdecimal(ll_riga, "quantita"))
	dw_righe.setitem(ll_r, "peso_netto", dw_6.getitemdecimal(ll_riga, "peso_netto"))
	dw_righe.setitem(ll_r, "fino", dw_6.getitemdecimal(ll_riga, "fino"))
	if ib_prezzi_file then
		if isnull(dw_6.getitemdecimal(ll_riga, "prezzo")) then
			dw_righe.setitem(ll_r, "prezzo", dw_6.getitemdecimal(ll_riga, "prezzo_manifattura"))
		else
			dw_righe.setitem(ll_r, "prezzo", dw_6.getitemdecimal(ll_riga, "prezzo"))
		end if
	end if
next

//articoli del mittente (per la descrizione degli articoli da creare)
dw_4.reset()
ll_art = wf_json_figlio(ljp, ll_root, "articoli")
ll_n = 0
if ll_art > 0 then ll_n = ljp.GetChildCount(ll_art)
for ll_i = 1 to ll_n
	ll_riga = dw_4.insertrow(0)
	wf_json_in_dw(ljp, ljp.GetChildItem(ll_art, ll_i), dw_4, ll_riga)
next
destroy ljp

//fascia
ls_num = dw_5.getitemstring(1, "num_documento")
if isnull(ls_num) then ls_num = "?"
ls_data = string(dw_5.getitemdate(1, "data_documento"), "dd/mm/yyyy")
if isnull(ls_data) then ls_data = "?"
ldc_peso = dw_5.getitemdecimal(1, "peso_netto")
if isnull(ldc_peso) then ldc_peso = 0
st_documento.text = "Documento " + ls_num + " del " + ls_data + "~r~n" + string(dw_6.rowcount()) + " righe, peso netto " + string(ldc_peso, "#,##0.00") + " g"
if not ib_prezzi_file then st_documento.text = st_documento.text + "~r~nsenza prezzi"
if is_rag_soc_mitt = "" then is_rag_soc_mitt = "(ragione sociale non indicata)"
st_mittente.text = "Mittente: " + is_rag_soc_mitt + "~r~nP.IVA " + is_piva_mitt

//intestatario: il conto con la partita IVA del mittente; se non c e resta quello dei valori base
ll_conto = wf_trova_conto(is_piva_mitt)
if ll_conto > 0 then
	dw_3.setitem(1, "id_intestatario", ll_conto)
	ls_rag = ""
	select a.ana_rag_sociale into :ls_rag
	from dba.conto c, dba.ana a
	where a.ana_id = c.ana_id
	and c.conto_id = :ll_conto;
	if isnull(ls_rag) then ls_rag = ""
	st_mittente.text = st_mittente.text + "~r~nIntestatario: " + trim(ls_rag)
else
	st_mittente.text = st_mittente.text + "~r~nP.IVA NON trovata: controllare l intestatario"
end if

wf_controlla_righe()

is_file = as_file
ib_letto = true
st_stato.text = "Da importare"
this.title = "Importa documento Silverdreams (.nita) - " + mid(as_file, lastpos(as_file, "\") + 1)
return 1
end function

public function long wf_trova_conto (string as_piva);//conto con quella partita IVA (anche scritta con IT davanti), 0 se non c e.
//Prima il conto dei valori base (id_conto_import), se ha quella partita IVA.
long ll_conto, ll_def
string ls_piva_it, ls_piva_def

if isnull(as_piva) or trim(as_piva) = "" then return 0
if upper(left(as_piva, 2)) = "IT" then as_piva = mid(as_piva, 3)
ls_piva_it = "IT" + as_piva

ll_def = 0
select id_conto_import into :ll_def from dba.val_base;
if ll_def > 0 then
	ls_piva_def = ""
	select a.ana_p_iva into :ls_piva_def
	from dba.conto c, dba.ana a
	where a.ana_id = c.ana_id
	and c.conto_id = :ll_def;
	if isnull(ls_piva_def) then ls_piva_def = ""
	ls_piva_def = trim(ls_piva_def)
	if ls_piva_def = as_piva or ls_piva_def = ls_piva_it then return ll_def
end if

ll_conto = 0
select min(c.conto_id) into :ll_conto
from dba.conto c, dba.ana a
where a.ana_id = c.ana_id
and (trim(a.ana_p_iva) = :as_piva or trim(a.ana_p_iva) = :ls_piva_it);
if sqlca.sqlcode <> 0 or isnull(ll_conto) then ll_conto = 0
return ll_conto
end function

public function long wf_trova_art (long al_id_art_mitt, string as_cod_mitt);//articolo di Sultak (utente 01/12/2026): art_codice = id_articolo di Silverdreams;
//SOLO se non c e: art_codice = codice articolo di Silverdreams. 0 = non trovato (si crea).
long ll_art
string ls_id

ll_art = 0
if al_id_art_mitt > 0 then
	ls_id = string(al_id_art_mitt)
	select min(art_id) into :ll_art from dba.art where art_codice = :ls_id;
	if sqlca.sqlcode <> 0 or isnull(ll_art) then ll_art = 0
end if
if ll_art = 0 and not isnull(as_cod_mitt) and trim(as_cod_mitt) <> "" then
	as_cod_mitt = trim(as_cod_mitt)
	select min(art_id) into :ll_art from dba.art where art_codice = :as_cod_mitt;
	if sqlca.sqlcode <> 0 or isnull(ll_art) then ll_art = 0
end if
return ll_art
end function

public function long wf_trova_titolo (string as_metallo, decimal adc_titolo);//titolo di Sultak da metallo (codice) e titolo, 0 se non c e
long ll_met, ll_tit

if isnull(as_metallo) or trim(as_metallo) = "" or adc_titolo < 0 then return 0
ll_met = 0
select min(met_id) into :ll_met from dba.metallo where met_metallo = :as_metallo;
if sqlca.sqlcode <> 0 or isnull(ll_met) or ll_met = 0 then return 0
ll_tit = 0
select min(tit_id) into :ll_tit from dba.titolo where tit_titolo = :adc_titolo and tit_met_id = :ll_met;
if sqlca.sqlcode <> 0 or isnull(ll_tit) then ll_tit = 0
return ll_tit
end function

public function long wf_trova_um (string as_um, ref string as_um_tipo);//unita di misura di Sultak dal simbolo di Nitatron, 0 se non c e
long ll_um

as_um_tipo = ""
if isnull(as_um) or trim(as_um) = "" then return 0
as_um = upper(trim(as_um))
ll_um = 0
select min(um_id) into :ll_um from dba.u_misura where upper(um_codice) = :as_um;
if sqlca.sqlcode <> 0 or isnull(ll_um) then return 0
if ll_um > 0 then
	select um_tipo into :as_um_tipo from dba.u_misura where um_id = :ll_um;
	if isnull(as_um_tipo) then as_um_tipo = ""
end if
return ll_um
end function

public subroutine wf_controlla_righe ();//per ogni riga: articolo di Sultak (o NUOVO), unita di misura, titolo. L esito va in griglia prima di importare.
long ll_r, ll_riga, ll_art, ll_id_mitt
string ls_esito, ls_cod, ls_tipo
integer li_ok = 0

for ll_r = 1 to dw_righe.rowcount()
	ll_riga = dw_righe.getitemnumber(ll_r, "riga_dw6")
	ls_esito = ""
	ll_id_mitt = dw_6.getitemnumber(ll_riga, "id_articolo")
	if isnull(ll_id_mitt) then ll_id_mitt = 0
	ll_art = wf_trova_art(ll_id_mitt, is_cod_art[ll_riga])
	il_art_sultak[ll_riga] = ll_art
	if ll_art > 0 then
		ls_cod = ""
		select art_codice into :ls_cod from dba.art where art_id = :ll_art;
		if isnull(ls_cod) then ls_cod = ""
		dw_righe.setitem(ll_r, "art_sultak", ls_cod)
	elseif ll_id_mitt > 0 then
		dw_righe.setitem(ll_r, "art_sultak", "NUOVO")
	else
		ls_esito += "manca l articolo; "
	end if
	if wf_trova_um(is_um[ll_riga], ls_tipo) = 0 then ls_esito += "UM '" + is_um[ll_riga] + "' non trovata; "
	if wf_trova_titolo(is_metallo[ll_riga], idc_titolo[ll_riga]) = 0 then ls_esito += "titolo '" + is_metallo[ll_riga] + " " + string(idc_titolo[ll_riga]) + "' non trovato; "
	if is_bol[ll_riga] = "" then ls_esito += "senza bollettina; "
	if ls_esito = "" then
		ls_esito = "Ok"
		li_ok++
	end if
	dw_righe.setitem(ll_r, "esito", ls_esito)
next
end subroutine

public subroutine wf_pulisci ();string ls_vuoto[]
decimal ldc_vuoto[]
long ll_vuoto[]
long ll_id_conto, ll_id_guida, ll_id_cat_codifica

dw_1.reset()
dw_2.reset()
dw_4.reset()
dw_5.reset()
dw_6.reset()
dw_7.reset()
dw_righe.reset()
is_bol = ls_vuoto
is_cod_art = ls_vuoto
is_um = ls_vuoto
is_metallo = ls_vuoto
idc_titolo = ldc_vuoto
il_art_sultak = ll_vuoto
is_file = ""
is_piva_mitt = ""
is_rag_soc_mitt = ""
ib_letto = false
ib_importato = false
ib_prezzi_file = true
st_mittente.text = "Mittente: -"
st_documento.text = "Aprire il file .nita ricevuto con la mail (di solito in Download)"
st_stato.text = ""
st_fascia.backcolor = 16771798
st_mittente.backcolor = 16771798
st_documento.backcolor = 16771798
st_stato.backcolor = 16771798
this.title = "Importa documento Silverdreams (.nita)"

//valori proposti come in w_imp_dati_nita
dw_3.reset()
dw_3.insertrow(1)
select id_guida_import, id_conto_import, id_cat_codifica_import
into :ll_id_guida, :ll_id_conto, :ll_id_cat_codifica
from dba.val_base;
dw_3.setitem(1, "id_guida", ll_id_guida)
dw_3.setitem(1, "id_intestatario", ll_id_conto)
dw_3.setitem(1, "id_cat_codifica", ll_id_cat_codifica)
end subroutine

on w_imp_nita.create
int iCurrent
call super::create
this.cb_apri=create cb_apri
this.cb_importa=create cb_importa
this.cb_pulisci=create cb_pulisci
this.cb_chiudi=create cb_chiudi
this.st_fascia=create st_fascia
this.st_mittente=create st_mittente
this.st_documento=create st_documento
this.st_stato=create st_stato
this.dw_3=create dw_3
this.dw_righe=create dw_righe
this.dw_1=create dw_1
this.dw_2=create dw_2
this.dw_4=create dw_4
this.dw_5=create dw_5
this.dw_6=create dw_6
this.dw_7=create dw_7
iCurrent=UpperBound(this.Control)
this.Control[iCurrent+1]=this.cb_apri
this.Control[iCurrent+2]=this.cb_importa
this.Control[iCurrent+3]=this.cb_pulisci
this.Control[iCurrent+4]=this.cb_chiudi
this.Control[iCurrent+5]=this.st_fascia
this.Control[iCurrent+6]=this.st_mittente
this.Control[iCurrent+7]=this.st_documento
this.Control[iCurrent+8]=this.st_stato
this.Control[iCurrent+9]=this.dw_3
this.Control[iCurrent+10]=this.dw_righe
this.Control[iCurrent+11]=this.dw_1
this.Control[iCurrent+12]=this.dw_2
this.Control[iCurrent+13]=this.dw_4
this.Control[iCurrent+14]=this.dw_5
this.Control[iCurrent+15]=this.dw_6
this.Control[iCurrent+16]=this.dw_7
end on

on w_imp_nita.destroy
call super::destroy
destroy(this.cb_apri)
destroy(this.cb_importa)
destroy(this.cb_pulisci)
destroy(this.cb_chiudi)
destroy(this.st_fascia)
destroy(this.st_mittente)
destroy(this.st_documento)
destroy(this.st_stato)
destroy(this.dw_3)
destroy(this.dw_righe)
destroy(this.dw_1)
destroy(this.dw_2)
destroy(this.dw_4)
destroy(this.dw_5)
destroy(this.dw_6)
destroy(this.dw_7)
end on

event open;call super::open;this.title = "Importa documento Silverdreams (.nita)"

dw_1.settransobject(sqlca)
dw_2.settransobject(sqlca)
dw_3.settransobject(sqlca)
dw_4.settransobject(sqlca)
dw_5.settransobject(sqlca)
dw_6.settransobject(sqlca)
dw_7.settransobject(sqlca)

wf_pulisci()
end event

event resize;//la griglia segue la finestra
long ll_w, ll_h

ll_w = newwidth - 2 * dw_righe.x
if ll_w < 2000 then ll_w = 2000
ll_h = newheight - dw_righe.y - 24
if ll_h < 600 then ll_h = 600
dw_righe.width = ll_w
dw_righe.height = ll_h
st_fascia.width = ll_w
cb_chiudi.x = dw_righe.x + ll_w - cb_chiudi.width
end event

type cb_apri from commandbutton within w_imp_nita
integer x = 37
integer y = 16
integer width = 430
integer height = 100
integer taborder = 10
integer textsize = -9
integer weight = 400
fontcharset fontcharset = ansi!
fontpitch fontpitch = variable!
fontfamily fontfamily = swiss!
string facename = "Segoe UI"
string text = "Apri file .nita"
end type

event clicked;integer li_ret
string ls_path, ls_file
string ls_profilo[]
ContextKeyword lcx_key

if ib_letto and not ib_importato then
	if messagebox("Attenzione!", "Il documento a video non e' stato importato. Aprire un altro file?", question!, yesno!, 2) = 2 then return
end if
//20261201 si parte da Download (dove finiscono gli allegati della mail), se non c e dalla cartella di Sultak
string ls_cartella
ls_cartella = ""
GetContextService("Keyword", lcx_key)
if lcx_key.GetContextKeywords("USERPROFILE", ls_profilo) > 0 then ls_cartella = ls_profilo[1] + "\Downloads"
if ls_cartella = "" or not DirectoryExists(ls_cartella) then ls_cartella = f_cartella_sultak()
li_ret = GetFileOpenName("Documento ricevuto", ls_path, ls_file, "nita", "Documenti Nita (*.nita),*.nita,JSON (*.json),*.json", ls_cartella)
if li_ret <> 1 then return
wf_pulisci()
SetPointer(HourGlass!)
if wf_leggi_nita(ls_path) <> 1 then wf_pulisci()
end event

type cb_importa from commandbutton within w_imp_nita
integer x = 494
integer y = 16
integer width = 430
integer height = 100
integer taborder = 20
integer textsize = -9
integer weight = 700
fontcharset fontcharset = ansi!
fontpitch fontpitch = variable!
fontfamily fontfamily = swiss!
string facename = "Segoe UI"
string text = "Importa"
end type

event clicked;//salvataggio come w_imp_dati_nita (testata doc, righe rdoc, articoli nuovi in art), tutto in una transazione
long ll_id_guida, ll_id_locazione, ll_id_causale, ll_id_esercizio, ll_id_reg, ll_null, ll_righe, ll_id_doc
long ll_num_prog_esistente, ll_id_conto, ll_num_prog, ll_riga_ins, ll_id_cat_codifica, ll_id_tit, ll_id_um
long ll_id_iva, ll_id_valuta, ll_num_bol, ll_id_bol_riga, ll_id_art, ll_id_art_mitt, ll_riga_art, ll_errori
date ldt_oggi, ldt_data_doc
string ls_tipo_reg, ls_numero, ls_tipo_num_registro, ls_des, ls_um_tipo, ls_cod_nuovo
integer i, li_num_registro, li_pos
decimal ldc_fino, ldc_calo, ldc_coef_calo, ldc_prezzo, ldc_pezzi

//20261224 licenza non valida: sola consultazione
if f_sola_consultazione(true) then return
setnull(ll_null)
if not ib_letto then
	messagebox("Attenzione!", "Aprire prima il file .nita.")
	return
end if
if ib_importato then
	messagebox("Attenzione!", "Documento gia' importato.")
	return
end if
dw_3.accepttext()
ll_id_conto = dw_3.getitemnumber(1, "id_intestatario")
if isnull(ll_id_conto) or ll_id_conto <= 0 then
	messagebox("Attenzione!", "Inserire l intestatario del documento!")
	return
end if
ll_id_guida = dw_3.getitemnumber(1, "id_guida")
if isnull(ll_id_guida) or ll_id_guida <= 0 then
	messagebox("Attenzione!", "Inserire il profilo documento!")
	return
end if
ll_id_cat_codifica = dw_3.getitemnumber(1, "id_cat_codifica")

ll_errori = 0
for i = 1 to dw_righe.rowcount()
	if dw_righe.getitemstring(i, "esito") <> "Ok" then ll_errori++
next
if ll_errori > 0 then
	if messagebox("Attenzione!", string(ll_errori) + " righe hanno un problema (colonna Esito, in rosso). Importare lo stesso?", question!, yesno!, 2) = 2 then return
end if

//iva e valuta dell intestatario
select c.iva_id, a.val_id into :ll_id_iva, :ll_id_valuta
from dba.conto c, dba.ana a
where c.conto_id = :ll_id_conto
and a.ana_id = c.ana_id;
if isnull(ll_id_iva) or ll_id_iva = 0 then
	select iva_id into :ll_id_iva from dba.val_base;
	if isnull(ll_id_iva) or ll_id_iva = 0 then
		messagebox("Attenzione!", "Iva non valorizzata in Valori Base: importazione annullata")
		return
	end if
end if
//con il profilo: registro (modello), magazzino, causale
select guida_reg_id, guida_id_magazzino, guida_caus_id
into :ls_tipo_num_registro, :ll_id_locazione, :ll_id_causale
from dba.guida
where guida_id = :ll_id_guida;
ls_tipo_reg = left(ls_tipo_num_registro, 2)
li_num_registro = integer(mid(ls_tipo_num_registro, 3, len(ls_tipo_num_registro)))
ldt_oggi = date(today())
select ese_id into :ll_id_esercizio
from dba.esercizio
where ese_data_inizio <= :ldt_oggi
and ese_data_fine >= :ldt_oggi;
ll_id_reg = 0
select reg_id into :ll_id_reg
from dba.registro
where reg_tipo = :ls_tipo_reg
and reg_numero = :li_num_registro
and reg_ese_id = :ll_id_esercizio;
if isnull(ll_id_reg) or ll_id_reg <= 0 then
	messagebox("Attenzione!", "Registro " + ls_tipo_num_registro + " dell esercizio in corso non trovato: importazione annullata")
	return
end if

//documento gia' importato?
ls_numero = dw_5.getitemstring(1, "num_documento")
ldt_data_doc = dw_5.getitemdate(1, "data_documento")
ll_num_prog_esistente = 0
select min(doc_num_prog) into :ll_num_prog_esistente
from dba.doc
where reg_id = :ll_id_reg
and doc_numero = :ls_numero
and doc_data = :ldt_data_doc;
if ll_num_prog_esistente > 0 then
	messagebox("Attenzione!", "Il documento " + ls_numero + " e' gia' stato importato al num. prog. " + string(ll_num_prog_esistente) + ".")
	return
end if

ll_num_prog = 0
select max(doc_num_prog) into :ll_num_prog from dba.doc where reg_id = :ll_id_reg and doc_num_prog > 0;
if isnull(ll_num_prog) then ll_num_prog = 0
ll_num_prog++

SetPointer(HourGlass!)
//testata
dw_1.reset()
ll_riga_ins = dw_1.insertrow(0)
dw_1.setitem(ll_riga_ins, "doc_conto_id", ll_id_conto)
dw_1.setitem(ll_riga_ins, "reg_id", ll_id_reg)
dw_1.setitem(ll_riga_ins, "guida_id", ll_id_guida)
dw_1.setitem(ll_riga_ins, "val_id", ll_id_valuta)
dw_1.setitem(ll_riga_ins, "doc_num_prog", ll_num_prog)
dw_1.setitem(ll_riga_ins, "doc_data_prog", ldt_oggi)
dw_1.setitem(ll_riga_ins, "doc_data", ldt_data_doc)
dw_1.setitem(ll_riga_ins, "doc_numero", ls_numero)
dw_1.setitem(ll_riga_ins, "nota", "PDA doc. importato (.nita) il " + string(datetime(today(), now()), "dd/mm/yy hh:mm:ss"))
if dw_1.update() <> 1 then
	rollback;
	messagebox("Attenzione!", "Testata NON salvata: " + sqlca.sqlerrtext)
	return
end if
ll_id_doc = dw_1.getitemnumber(1, "doc_id")
if isnull(ll_id_doc) or ll_id_doc <= 0 then
	rollback;
	messagebox("Attenzione!", "Testata NON salvata (id documento non restituito).")
	return
end if

//righe
dw_2.reset()
for i = 1 to dw_righe.rowcount()
	ll_righe = dw_righe.getitemnumber(i, "riga_dw6")
	ll_riga_ins = dw_2.insertrow(0)
	dw_2.setitem(ll_riga_ins, "rdoc_numero", ll_riga_ins)
	dw_2.setitem(ll_riga_ins, "rdoc_doc_id", ll_id_doc)
	dw_2.setitem(ll_riga_ins, "iva_id", ll_id_iva)
	dw_2.setitem(ll_riga_ins, "chius_forzata", "N")
	dw_2.setitem(ll_riga_ins, "stampa", "S")
	dw_2.setitem(ll_riga_ins, "causale_id", ll_id_causale)
	dw_2.setitem(ll_riga_ins, "mag_id", ll_id_locazione)
	dw_2.setitem(ll_riga_ins, "rdoc_non_prezioso", 0)
	ldc_pezzi = dw_6.getitemdecimal(ll_righe, "quantita")
	dw_2.setitem(ll_riga_ins, "rdoc_qta", ldc_pezzi)
	//bollettina: numero (7 cifre) e riga della bollettina di Silverdreams, come w_imp_dati_nita
	ll_id_bol_riga = dw_6.getitemnumber(ll_righe, "provv_imp_subage_2")
	dw_2.setitem(ll_riga_ins, "id_taglia", ll_id_bol_riga)
	ll_num_bol = 0
	if is_bol[ll_righe] <> "" then ll_num_bol = long(is_bol[ll_righe])
	if ll_num_bol > 0 then dw_2.setitem(ll_riga_ins, "num_bollettina", ll_num_bol)
	//descrizione (senza le aggiunte dei txt vecchi)
	ls_des = dw_righe.getitemstring(i, "descrizione")
	dw_2.setitem(ll_riga_ins, "rdoc_descrizione", ls_des)
	//unita di misura e prezzo
	ll_id_um = wf_trova_um(is_um[ll_righe], ls_um_tipo)
	if ll_id_um > 0 then dw_2.setitem(ll_riga_ins, "um_id", ll_id_um)
	if ib_prezzi_file then
		ldc_prezzo = dw_6.getitemdecimal(ll_righe, "prezzo")
		if isnull(ldc_prezzo) then ldc_prezzo = dw_6.getitemdecimal(ll_righe, "prezzo_manifattura")
		if ldc_prezzo > 0 and ll_id_um > 0 then
			if ls_um_tipo = "N" then
				dw_2.setitem(ll_riga_ins, "rdoc_pr_pezzo", ldc_prezzo)
			else
				dw_2.setitem(ll_riga_ins, "rdoc_pr_man", ldc_prezzo)
			end if
		end if
	end if
	//titolo
	ll_id_tit = wf_trova_titolo(is_metallo[ll_righe], idc_titolo[ll_righe])
	if ll_id_tit > 0 then dw_2.setitem(ll_riga_ins, "tit_id", ll_id_tit) else setnull(ll_id_tit)
	//pesi
	dw_2.setitem(ll_riga_ins, "rdoc_peso", dw_6.getitemdecimal(ll_righe, "peso_netto"))
	ldc_fino = dw_6.getitemdecimal(ll_righe, "fino")
	ldc_calo = dw_6.getitemdecimal(ll_righe, "calo")
	if isnull(ldc_fino) then ldc_fino = 0
	if isnull(ldc_calo) then ldc_calo = 0
	dw_2.setitem(ll_riga_ins, "finoecalo", ldc_fino + ldc_calo)
	ldc_coef_calo = dw_6.getitemdecimal(ll_righe, "coef_calo")
	dw_2.setitem(ll_riga_ins, "rdoc_calo", ldc_coef_calo)
	//articolo: trovato prima (wf_controlla_righe), se no si crea con art_codice = id_articolo di Silverdreams
	ll_id_art = il_art_sultak[ll_righe]
	ll_id_art_mitt = dw_6.getitemnumber(ll_righe, "id_articolo")
	if ll_id_art <= 0 and ll_id_art_mitt > 0 then
		//potrebbe averlo creato una riga prima, con lo stesso articolo
		ll_id_art = wf_trova_art(ll_id_art_mitt, "")
	end if
	if ll_id_art <= 0 and ll_id_art_mitt > 0 then
		ls_cod_nuovo = string(ll_id_art_mitt)
		ll_riga_art = dw_4.find("id_articolo=" + ls_cod_nuovo, 1, dw_4.rowcount())
		if ll_riga_art > 0 then ls_des = dw_4.getitemstring(ll_riga_art, "descrizione")
		if isnull(ls_des) then ls_des = ""
		//utente 01/12/2026: il codice articolo di Silverdreams va nella descrizione dell articolo Sultak
		if is_cod_art[ll_righe] <> "" then ls_des = is_cod_art[ll_righe] + " - " + ls_des
		ls_des = left(ls_des, 80)	//art_descrizione char(80)
		dw_7.reset()
		dw_7.insertrow(1)
		dw_7.setitem(1, "art_codice", ls_cod_nuovo)
		dw_7.setitem(1, "art_descrizione", ls_des)
		dw_7.setitem(1, "art_id_codifica", ll_id_cat_codifica)
		dw_7.setitem(1, "usa_in_magazzino", "S")
		dw_7.setitem(1, "art_tit_preferenziale", ll_id_tit)
		dw_7.setitem(1, "art_calo_preferenziale", ldc_coef_calo)
		if dw_7.update() <> 1 then
			rollback;
			messagebox("Attenzione!", "Articolo " + ls_cod_nuovo + " NON creato: " + sqlca.sqlerrtext + "~r~nImportazione annullata.")
			return
		end if
		ll_id_art = dw_7.getitemnumber(1, "art_id")
		il_art_sultak[ll_righe] = ll_id_art
		dw_righe.setitem(i, "art_sultak", ls_cod_nuovo + " (creato)")
	end if
	if ll_id_art > 0 then dw_2.setitem(ll_riga_ins, "rdoc_art_id", ll_id_art)
next
if dw_2.update() <> 1 then
	rollback;
	messagebox("Attenzione!", "Righe NON salvate: " + sqlca.sqlerrtext + "~r~nImportazione annullata.")
	return
end if
commit;

ib_importato = true
st_stato.text = "IMPORTATO: num. prog. " + string(ll_num_prog)
st_fascia.backcolor = 13434828
st_mittente.backcolor = 13434828
st_documento.backcolor = 13434828
st_stato.backcolor = 13434828
messagebox("Importazione", "Documento " + ls_numero + " importato al num. prog. " + string(ll_num_prog) + " (" + string(dw_2.rowcount()) + " righe).")
end event

type cb_pulisci from commandbutton within w_imp_nita
integer x = 951
integer y = 16
integer width = 430
integer height = 100
integer taborder = 30
integer textsize = -9
integer weight = 400
fontcharset fontcharset = ansi!
fontpitch fontpitch = variable!
fontfamily fontfamily = swiss!
string facename = "Segoe UI"
string text = "Pulisci"
end type

event clicked;if ib_letto and not ib_importato then
	if messagebox("Attenzione!", "Il documento a video non e' stato importato. Pulire lo stesso?", question!, yesno!, 2) = 2 then return
end if
wf_pulisci()
end event

type cb_chiudi from commandbutton within w_imp_nita
integer x = 5100
integer y = 16
integer width = 430
integer height = 100
integer taborder = 40
integer textsize = -9
integer weight = 400
fontcharset fontcharset = ansi!
fontpitch fontpitch = variable!
fontfamily fontfamily = swiss!
string facename = "Segoe UI"
string text = "Chiudi"
end type

event clicked;close(parent)
end event

type st_fascia from statictext within w_imp_nita
integer x = 37
integer y = 132
integer width = 5490
integer height = 268
integer textsize = -9
integer weight = 400
fontcharset fontcharset = ansi!
fontpitch fontpitch = variable!
fontfamily fontfamily = swiss!
string facename = "Segoe UI"
long textcolor = 33554432
long backcolor = 16771798
boolean focusrectangle = false
end type

type st_mittente from statictext within w_imp_nita
integer x = 69
integer y = 148
integer width = 1500
integer height = 236
boolean bringtotop = true
integer textsize = -9
integer weight = 700
fontcharset fontcharset = ansi!
fontpitch fontpitch = variable!
fontfamily fontfamily = swiss!
string facename = "Segoe UI"
long textcolor = 33554432
long backcolor = 16771798
string text = "Mittente: -"
boolean focusrectangle = false
end type

type st_documento from statictext within w_imp_nita
integer x = 1600
integer y = 148
integer width = 1300
integer height = 236
boolean bringtotop = true
integer textsize = -9
integer weight = 400
fontcharset fontcharset = ansi!
fontpitch fontpitch = variable!
fontfamily fontfamily = swiss!
string facename = "Segoe UI"
long textcolor = 33554432
long backcolor = 16771798
string text = "-"
boolean focusrectangle = false
end type

type st_stato from statictext within w_imp_nita
integer x = 1408
integer y = 32
integer width = 1500
integer height = 80
integer textsize = -9
integer weight = 700
fontcharset fontcharset = ansi!
fontpitch fontpitch = variable!
fontfamily fontfamily = swiss!
string facename = "Segoe UI"
long textcolor = 33554432
long backcolor = 16771798
boolean focusrectangle = false
end type

type dw_3 from udw_001 within w_imp_nita
integer x = 2950
integer y = 160
integer width = 2160
integer height = 220
integer taborder = 50
boolean bringtotop = true
string title = "Dati"
string dataobject = "d_dati_imp"
end type

type dw_righe from udw_001 within w_imp_nita
integer x = 37
integer y = 420
integer width = 5490
integer height = 2150
integer taborder = 60
string title = "righe"
string dataobject = "d_imp_nita_righe"
boolean hscrollbar = true
boolean vscrollbar = true
end type

type dw_1 from udw_001 within w_imp_nita
boolean visible = false
integer x = 37
integer y = 2500
integer width = 402
integer height = 100
string dataobject = "d_doc_imp"
end type

type dw_2 from udw_001 within w_imp_nita
boolean visible = false
integer x = 457
integer y = 2500
integer width = 402
integer height = 100
string dataobject = "d_rigadoc_imp"
end type

type dw_4 from udw_001 within w_imp_nita
boolean visible = false
integer x = 878
integer y = 2500
integer width = 402
integer height = 100
string dataobject = "ds_articolo_2016"
end type

type dw_5 from udw_001 within w_imp_nita
boolean visible = false
integer x = 1298
integer y = 2500
integer width = 402
integer height = 100
string dataobject = "ds_documento_2016"
end type

type dw_6 from udw_001 within w_imp_nita
boolean visible = false
integer x = 1719
integer y = 2500
integer width = 402
integer height = 100
string dataobject = "ds_riga_documento_2016"
end type

type dw_7 from udw_001 within w_imp_nita
boolean visible = false
integer x = 2139
integer y = 2500
integer width = 402
integer height = 100
string dataobject = "d_art_imp"
end type
