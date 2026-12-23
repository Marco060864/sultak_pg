forward
global type n_controlla_fat_e from nonvisualobject
end type
end forward

global type n_controlla_fat_e from nonvisualobject
end type
global n_controlla_fat_e n_controlla_fat_e

type variables
//20261215 controllo di un file XML di fattura elettronica prima dell invio all Agenzia (SdI).
//Si usa da f_controlla_fat_e. Due parti:
//1) schema ufficiale FatturaPA (XSD) con MSXML 6: campi mancanti, fuori posto, formati (date, importi, decimali, codici);
//2) i conti e le regole che lo SdI rifa' (codici di scarto 00419/00421/00422/00423/00427/00429/00430/00403) piu'
//   avvisi: ricalcolo del portale senza arrotondare, totale e pagamento, castelletto del documento nel db,
//   fattura gia' inviata (fe_invio), bollo, TD24 con DDT e termine del 15,
//   20261221 riferimento normativo dei riepiloghi (testo unico IVA dal 2027) confrontato con la tabella IVA.
//ERRORI = lo SdI scarterebbe il file; AVVISI = da guardare, il file passa.
public:
integer ii_errori = 0
integer ii_avvisi = 0
string is_file_xsd = ""
string is_file_log = ""
private:
string is_err[]
string is_avv[]
string is_info[]
string is_file = ""
long il_id_doc = 0
string is_ns = "http://ivaservizi.agenziaentrate.gov.it/docs/xsd/fatture/v1.2"
string is_nome_xsd = "Schema_del_file_xml_FatturaPA_v1.2.2.xsd"
end variables

forward prototypes
public function integer of_controlla (string as_file, long al_id_doc)
public function string of_rapporto (integer ai_max_righe)
private subroutine of_errore (string as_testo)
private subroutine of_avviso (string as_testo)
private subroutine of_info (string as_testo)
private function decimal of_dec (string as_val)
private function string of_testo (oleobject ao_nodo, string as_xpath)
private function long of_conta (oleobject ao_nodo, string as_xpath)
private function boolean of_piva_valida (string as_piva)
private function string of_cerca_xsd ()
private function string of_sostituisci (string as_testo, string as_da, string as_a)
private function string of_xpath_breve (string as_xpath)
private function date of_data (string as_data)
private function string of_euro (decimal adc_val, integer ai_dec)
private subroutine of_schema ()
private subroutine of_dati ()
private subroutine of_scrivi_log ()
private subroutine of_rif_normativo (string as_prefisso, date adt_data, long al_id, decimal adc_al[], string as_na[], string as_rif[])
private function boolean of_rif_vecchio (string as_rif)
end prototypes

public function integer of_controlla (string as_file, long al_id_doc);//20261215 controlla il file; ritorna -1 se ci sono errori, 1 se solo avvisi, 0 se tutto a posto.
//al_id_doc = documento della fattura (0 = non noto: lo si cerca per numero, data e tipo documento)
string ls_vuoto[]

is_err = ls_vuoto
is_avv = ls_vuoto
is_info = ls_vuoto
ii_errori = 0
ii_avvisi = 0
is_file_log = ""
if isnull(as_file) then as_file = ""
if isnull(al_id_doc) then al_id_doc = 0
is_file = as_file
il_id_doc = al_id_doc

if as_file = "" then
	of_errore("Nessun file indicato.")
	return -1
end if
if not FileExists(as_file) then
	of_errore("Il file " + as_file + " non esiste.")
	return -1
end if

of_schema()
of_dati()
of_scrivi_log()

if ii_errori > 0 then return -1
if ii_avvisi > 0 then return 1
return 0
end function

public function string of_rapporto (integer ai_max_righe);//20261215 testo da mostrare: errori, avvisi e controlli fatti (al massimo ai_max_righe righe per gruppo)
string ls_txt, ls_nome
long ll_i, ll_n, ll_p

ls_nome = is_file
ll_p = LastPos(ls_nome, "\")
if ll_p > 0 then ls_nome = mid(ls_nome, ll_p + 1)
ls_txt = "File: " + ls_nome + "~r~n"

if ii_errori > 0 then
	ls_txt += "~r~nERRORI (" + string(ii_errori) + "): con questi l'Agenzia SCARTA il file~r~n"
	ll_n = upperbound(is_err)
	for ll_i = 1 to ll_n
		if ai_max_righe > 0 and ll_i > ai_max_righe then
			ls_txt += "  ... e altri " + string(ll_n - ai_max_righe) + "~r~n"
			exit
		end if
		ls_txt += "- " + is_err[ll_i] + "~r~n"
	next
end if
if ii_avvisi > 0 then
	ls_txt += "~r~nAVVISI (" + string(ii_avvisi) + "): da guardare, il file passa~r~n"
	ll_n = upperbound(is_avv)
	for ll_i = 1 to ll_n
		if ai_max_righe > 0 and ll_i > ai_max_righe then
			ls_txt += "  ... e altri " + string(ll_n - ai_max_righe) + "~r~n"
			exit
		end if
		ls_txt += "- " + is_avv[ll_i] + "~r~n"
	next
end if
if ii_errori = 0 and ii_avvisi = 0 then
	ls_txt += "~r~nNessun errore e nessun avviso.~r~n"
end if
ll_n = upperbound(is_info)
if ll_n > 0 then
	ls_txt += "~r~nControlli fatti:~r~n"
	for ll_i = 1 to ll_n
		ls_txt += "- " + is_info[ll_i] + "~r~n"
	next
end if
if is_file_log <> "" then ls_txt += "~r~nElenco completo in " + is_file_log
return ls_txt
end function

private subroutine of_errore (string as_testo);if isnull(as_testo) then as_testo = "(testo vuoto)"
ii_errori ++
is_err[ii_errori] = as_testo
end subroutine

private subroutine of_avviso (string as_testo);if isnull(as_testo) then as_testo = "(testo vuoto)"
ii_avvisi ++
is_avv[ii_avvisi] = as_testo
end subroutine

private subroutine of_info (string as_testo);if isnull(as_testo) then as_testo = "(testo vuoto)"
is_info[upperbound(is_info) + 1] = as_testo
end subroutine

private function decimal of_dec (string as_val);//20261215 numero dell XML (punto decimale) -> decimal, senza dipendere dalle impostazioni internazionali.
//Tiene solo cifre, punto e segno meno (nell XML ci sono anche tabulazioni dentro i valori).
string ls_pulito, ls_c, ls_int, ls_dec
long ll_i, ll_p
boolean lb_neg = false
decimal ldc_ret

if isnull(as_val) then return 0
ls_pulito = ""
for ll_i = 1 to len(as_val)
	ls_c = mid(as_val, ll_i, 1)
	if (ls_c >= "0" and ls_c <= "9") or ls_c = "." then
		ls_pulito += ls_c
	elseif ls_c = "-" then
		lb_neg = true
	end if
next
if ls_pulito = "" then return 0
ll_p = pos(ls_pulito, ".")
if ll_p > 0 then
	ls_int = left(ls_pulito, ll_p - 1)
	ls_dec = mid(ls_pulito, ll_p + 1)
else
	ls_int = ls_pulito
	ls_dec = ""
end if
if ls_int = "" then ls_int = "0"
ldc_ret = dec(ls_int)
if ls_dec <> "" then
	if pos(ls_dec, ".") = 0 then ldc_ret += dec(ls_dec) / dec("1" + fill("0", len(ls_dec)))
end if
if lb_neg then ldc_ret = - ldc_ret
return ldc_ret
end function

private function string of_testo (oleobject ao_nodo, string as_xpath);//20261215 testo del primo nodo trovato con as_xpath ("" se non c'e')
OLEObject lo_nl
long ll_n
string ls_ret = ""

lo_nl = ao_nodo.selectNodes(as_xpath)
ll_n = lo_nl.length
if ll_n > 0 then
	ls_ret = string(lo_nl.item(0).text)
	if isnull(ls_ret) then ls_ret = ""
end if
return trim(ls_ret)
end function

private function long of_conta (oleobject ao_nodo, string as_xpath);//20261215 quanti nodi trova as_xpath
OLEObject lo_nl
long ll_n

lo_nl = ao_nodo.selectNodes(as_xpath)
ll_n = lo_nl.length
if isnull(ll_n) then ll_n = 0
return ll_n
end function

private function boolean of_piva_valida (string as_piva);//20261215 cifra di controllo della partita IVA italiana (11 cifre)
long ll_i, ll_c, ll_somma = 0

if isnull(as_piva) then return false
if len(as_piva) <> 11 then return false
for ll_i = 1 to 11
	if mid(as_piva, ll_i, 1) < "0" or mid(as_piva, ll_i, 1) > "9" then return false
next
for ll_i = 1 to 10
	ll_c = long(mid(as_piva, ll_i, 1))
	if mod(ll_i, 2) = 0 then
		ll_c = ll_c * 2
		if ll_c > 9 then ll_c = ll_c - 9
	end if
	ll_somma += ll_c
next
return mod(10 - mod(ll_somma, 10), 10) = long(mid(as_piva, 11, 1))
end function

private function string of_cerca_xsd ();//20261215 schema ufficiale: XSD_FE nella cartella di Sultak (f_cartella_sultak, di solito C:\sultak\XSD_FE).
//Lo schema importa xmldsig-core-schema.xsd, che deve stare nella stessa cartella.
string ls_file

ls_file = f_cartella_sultak() + "\XSD_FE\" + is_nome_xsd
if FileExists(ls_file) then return ls_file
return ""
end function

private function string of_sostituisci (string as_testo, string as_da, string as_a);//20261215 sostituisce tutte le volte as_da con as_a (riparte dopo il pezzo messo: niente giri infiniti)
long ll_p

if isnull(as_testo) then return ""
if isnull(as_da) or as_da = "" then return as_testo
if isnull(as_a) then as_a = ""
ll_p = pos(as_testo, as_da)
do while ll_p > 0
	as_testo = replace(as_testo, ll_p, len(as_da), as_a)
	ll_p = pos(as_testo, as_da, ll_p + len(as_a))
loop
return as_testo
end function

private function string of_xpath_breve (string as_xpath);//20261215 da "/*[local-name()=...]/FatturaElettronicaBody[1]/DatiBeniServizi[1]/DettaglioLinee[82]/PrezzoUnitario[1]"
//a "DatiBeniServizi/DettaglioLinee[82]/PrezzoUnitario"
long ll_p

if isnull(as_xpath) then return ""
ll_p = pos(as_xpath, "FatturaElettronicaBody")
if ll_p = 0 then ll_p = pos(as_xpath, "FatturaElettronicaHeader")
if ll_p > 0 then as_xpath = mid(as_xpath, ll_p)
as_xpath = of_sostituisci(as_xpath, "[1]", "")
as_xpath = of_sostituisci(as_xpath, "FatturaElettronicaBody/", "")
as_xpath = of_sostituisci(as_xpath, "FatturaElettronicaHeader/", "")
return as_xpath
end function

private function date of_data (string as_data);//20261215 "AAAA-MM-GG" -> date (1900-01-01 se non valida)
if isnull(as_data) then return date(1900, 1, 1)
if len(as_data) < 10 then return date(1900, 1, 1)
if not isnumber(left(as_data, 4)) or not isnumber(mid(as_data, 6, 2)) or not isnumber(mid(as_data, 9, 2)) then return date(1900, 1, 1)
return date(integer(left(as_data, 4)), integer(mid(as_data, 6, 2)), integer(mid(as_data, 9, 2)))
end function

private function string of_euro (decimal adc_val, integer ai_dec);//20261215 importo per i messaggi
if isnull(adc_val) then return "(vuoto)"
if ai_dec <= 2 then return string(adc_val, "#,##0.00")
return string(adc_val, "#,##0." + fill("0", ai_dec))
end function

private subroutine of_schema ();//20261215 parte 1: validazione con lo schema ufficiale (MSXML 6)
OLEObject lo_sc, lo_doc, lo_err, lo_all
integer li_ret
long ll_i, ll_n
boolean lb_ok
string ls_reason, ls_path

is_file_xsd = of_cerca_xsd()
if is_file_xsd = "" then
	of_avviso("Schema ufficiale non trovato (" + is_nome_xsd + " in " + f_cartella_sultak() + "\XSD_FE): controllo dello schema NON fatto.")
	return
end if

lo_sc = create OLEObject
lo_doc = create OLEObject
try
	li_ret = lo_sc.ConnectToNewObject("Msxml2.XMLSchemaCache.6.0")
	if li_ret <> 0 then
		of_avviso("MSXML 6 non disponibile su questo PC (errore " + string(li_ret) + "): controllo dello schema NON fatto.")
		destroy lo_sc
		destroy lo_doc
		return
	end if
	li_ret = lo_doc.ConnectToNewObject("Msxml2.DOMDocument.6.0")
	if li_ret <> 0 then
		of_avviso("MSXML 6 non disponibile su questo PC (errore " + string(li_ret) + "): controllo dello schema NON fatto.")
		lo_sc.DisconnectObject()
		destroy lo_sc
		destroy lo_doc
		return
	end if
	lo_sc.add(is_ns, is_file_xsd)
	lo_doc.async = false
	lo_doc.validateOnParse = true
	lo_doc.resolveExternals = false
	lo_doc.setProperty("MultipleErrorMessages", true)
	lo_doc.schemas = lo_sc
	lb_ok = lo_doc.load(is_file)
	if lb_ok then
		of_info("Schema ufficiale FatturaPA 1.2.2: file conforme.")
	else
		lo_err = lo_doc.parseError
		lo_all = lo_err.allErrors
		ll_n = lo_all.length
		if isnull(ll_n) then ll_n = 0
		if ll_n = 0 then
			ls_reason = string(lo_err.reason)
			of_errore("Schema: " + trim(of_sostituisci(of_sostituisci(ls_reason, "~r~n", " "), "~n", " ")) + " (riga " + string(lo_err.line) + " del file)")
		else
			for ll_i = 0 to ll_n - 1
				ls_reason = string(lo_all.item(ll_i).reason)
				ls_path = string(lo_all.item(ll_i).errorXPath)
				ls_reason = trim(of_sostituisci(of_sostituisci(ls_reason, "~r~n", " "), "~n", " "))
				of_errore("Schema: " + ls_reason + " [" + of_xpath_breve(ls_path) + "]")
			next
		end if
		of_info("Schema ufficiale FatturaPA 1.2.2: file NON conforme.")
	end if
catch (RuntimeError e_schema)
	of_avviso("Controllo dello schema non riuscito: " + e_schema.getmessage())
end try
lo_doc.DisconnectObject()
lo_sc.DisconnectObject()
destroy lo_doc
destroy lo_sc
end subroutine

private subroutine of_dati ();//20261215 parte 2: i conti e le regole dello SdI, piu' gli avvisi
OLEObject lo_doc, lo_root, lo_bodies, lo_body, lo_righe, lo_riga, lo_riep, lo_r, lo_pag, lo_ddt_l, lo_ddt
OLEObject lo_cassa_l, lo_cassa //20261215 cassa previdenziale
long ll_ncassa
decimal ldc_cassa
integer li_ret
long ll_b, ll_nb, ll_i, ll_n, ll_j, ll_k, ll_nr, ll_sconti, ll_cnt, ll_id, ll_nddt, ll_invio, ll_npag
boolean lb_ok, lb_trovato, lb_td24
string ls_prefisso, ls_tipo, ls_numero, ls_num_corto, ls_data, ls_nl, ls_q, ls_pu, ls_pt, ls_al, ls_na, ls_key
string ls_chiavi[], ls_vuoto[], ls_riep_chiavi[], ls_nome, ls_paese, ls_codice, ls_cf, ls_formato, ls_cod_dest, ls_trasm
string ls_data_invio, ls_tot_doc, ls_bollo, ls_dataddt
decimal ldc_somme[], ldc_vuoto[], ldc_q, ldc_pu, ldc_pt, ldc_calc, ldc_diff, ldc_max_diff, ldc_portale, ldc_somma_pt
decimal ldc_imp, ldc_iva, ldc_arr, ldc_al, ldc_somma, ldc_tot_riep, ldc_tot_doc, ldc_pag, ldc_db, ldc_bollo_base
date ldt_data, ldt_ddt, ldt_limite
datetime ldt_invio, ldt_primo_invio
decimal ldc_riep_al[] //20261221 riferimento normativo dei riepiloghi
string ls_riep_na[], ls_riep_rif[]
string ls_nl_viste[], ls_nl_doppi //20261221 NumeroLinea ripetuti
long ll_nl_doppi

lo_doc = create OLEObject
try
	li_ret = lo_doc.ConnectToNewObject("Msxml2.DOMDocument.6.0")
	if li_ret <> 0 then
		of_avviso("MSXML 6 non disponibile su questo PC (errore " + string(li_ret) + "): conti NON controllati.")
		destroy lo_doc
		return
	end if
	lo_doc.async = false
	lo_doc.validateOnParse = false
	lo_doc.resolveExternals = false
	lo_doc.setProperty("SelectionLanguage", "XPath")
	lb_ok = lo_doc.load(is_file)
	if not lb_ok then
		of_errore("Il file non e' un XML leggibile: " + trim(of_sostituisci(string(lo_doc.parseError.reason), "~r~n", " ")) + " (riga " + string(lo_doc.parseError.line) + ")")
		lo_doc.DisconnectObject()
		destroy lo_doc
		return
	end if
	lo_root = lo_doc.documentElement

	//--- nome del file (codice 00001): IT + codice + _ + 5 caratteri + .xml
	ls_nome = is_file
	ll_k = LastPos(ls_nome, "\")
	if ll_k > 0 then ls_nome = mid(ls_nome, ll_k + 1)
	ll_k = pos(ls_nome, "_")
	lb_ok = true
	if ll_k < 4 then lb_ok = false
	if lb_ok then
		if upper(right(ls_nome, 4)) <> ".XML" then lb_ok = false
		if len(ls_nome) - ll_k - 4 <> 5 then lb_ok = false
	end if
	if not lb_ok then of_errore("Nome del file non valido (" + ls_nome + "): deve essere IT + partita IVA + _ + 5 caratteri + .xml (scarto 00001).")
	ls_trasm = of_testo(lo_root, "FatturaElettronicaHeader/DatiTrasmissione/IdTrasmittente/IdPaese") + of_testo(lo_root, "FatturaElettronicaHeader/DatiTrasmissione/IdTrasmittente/IdCodice")
	if lb_ok and upper(left(ls_nome, ll_k - 1)) <> upper(ls_trasm) then
		of_avviso("Il nome del file comincia con " + left(ls_nome, ll_k - 1) + " ma il trasmittente nel file e' " + ls_trasm + ".")
	end if

	//--- partite IVA e codice destinatario
	ls_paese = of_testo(lo_root, "FatturaElettronicaHeader/CedentePrestatore/DatiAnagrafici/IdFiscaleIVA/IdPaese")
	ls_codice = of_testo(lo_root, "FatturaElettronicaHeader/CedentePrestatore/DatiAnagrafici/IdFiscaleIVA/IdCodice")
	if ls_paese = "IT" and not of_piva_valida(ls_codice) then of_errore("Partita IVA del cedente (noi) non valida: " + ls_codice + ".")
	ls_paese = of_testo(lo_root, "FatturaElettronicaHeader/CessionarioCommittente/DatiAnagrafici/IdFiscaleIVA/IdPaese")
	ls_codice = of_testo(lo_root, "FatturaElettronicaHeader/CessionarioCommittente/DatiAnagrafici/IdFiscaleIVA/IdCodice")
	if ls_paese = "IT" and ls_codice <> "" then
		if not of_piva_valida(ls_codice) then of_errore("Partita IVA del cliente non valida: " + ls_codice + " (la cifra di controllo non torna).")
	end if
	ls_cf = of_testo(lo_root, "FatturaElettronicaHeader/CessionarioCommittente/DatiAnagrafici/CodiceFiscale")
	if len(ls_cf) = 11 and isnumber(ls_cf) then
		if not of_piva_valida(ls_cf) then of_errore("Codice fiscale numerico del cliente non valido: " + ls_cf + ".")
	end if
	ls_formato = of_testo(lo_root, "FatturaElettronicaHeader/DatiTrasmissione/FormatoTrasmissione")
	ls_cod_dest = of_testo(lo_root, "FatturaElettronicaHeader/DatiTrasmissione/CodiceDestinatario")
	if ls_formato = "FPR12" and len(ls_cod_dest) <> 7 then of_errore("Codice destinatario '" + ls_cod_dest + "': fra privati deve avere 7 caratteri (scarto 00427).")
	if ls_cod_dest = "0000000" and of_testo(lo_root, "FatturaElettronicaHeader/DatiTrasmissione/PECDestinatario") = "" then
		of_avviso("Codice destinatario 0000000 senza PEC: il cliente trovera' la fattura solo nella sua area riservata dell'Agenzia.")
	end if
	of_info("Nome del file, partite IVA, codice destinatario.")

	lo_bodies = lo_root.selectNodes("FatturaElettronicaBody")
	ll_nb = lo_bodies.length
	for ll_b = 0 to ll_nb - 1
		lo_body = lo_bodies.item(ll_b)
		ls_tipo = of_testo(lo_body, "DatiGenerali/DatiGeneraliDocumento/TipoDocumento")
		ls_numero = of_testo(lo_body, "DatiGenerali/DatiGeneraliDocumento/Numero")
		ls_data = of_testo(lo_body, "DatiGenerali/DatiGeneraliDocumento/Data")
		ldt_data = of_data(ls_data)
		if ll_nb > 1 then
			ls_prefisso = "Fattura " + ls_numero + ": "
		else
			ls_prefisso = ""
		end if
		if ldt_data > today() then of_errore(ls_prefisso + "la data della fattura (" + string(ldt_data, "dd/mm/yyyy") + ") e' nel futuro (scarto 00403).")

		//--- righe
		ls_chiavi = ls_vuoto
		ldc_somme = ldc_vuoto
		ldc_max_diff = 0
		ldc_portale = 0
		ldc_somma_pt = 0
		ll_sconti = 0
		ls_nl_viste = ls_vuoto
		ls_nl_doppi = ""
		ll_nl_doppi = 0
		lo_righe = lo_body.selectNodes("DatiBeniServizi/DettaglioLinee")
		ll_n = lo_righe.length
		for ll_i = 0 to ll_n - 1
			lo_riga = lo_righe.item(ll_i)
			ls_nl = of_testo(lo_riga, "NumeroLinea")
			//20261221 NumeroLinea ripetuto (fattura 197: il bollo prendeva il numero di una riga gia' usata).
			//Lo SdI non lo scarta, ma i riferimenti alle righe (DDT, ordini) diventano ambigui: avviso.
			lb_trovato = false
			for ll_j = 1 to upperbound(ls_nl_viste)
				if ls_nl_viste[ll_j] = ls_nl then
					lb_trovato = true
					exit
				end if
			next
			if lb_trovato then
				ll_nl_doppi ++
				if ll_nl_doppi <= 10 then
					if ls_nl_doppi <> "" then ls_nl_doppi += ", "
					ls_nl_doppi += ls_nl + " (" + left(of_testo(lo_riga, "Descrizione"), 30) + ")"
				end if
			else
				ls_nl_viste[upperbound(ls_nl_viste) + 1] = ls_nl
			end if
			ls_q = of_testo(lo_riga, "Quantita")
			ls_pu = of_testo(lo_riga, "PrezzoUnitario")
			ls_pt = of_testo(lo_riga, "PrezzoTotale")
			ls_al = of_testo(lo_riga, "AliquotaIVA")
			ls_na = of_testo(lo_riga, "Natura")
			ldc_al = of_dec(ls_al)
			if ldc_al = 0 and ls_na = "" then of_errore(ls_prefisso + "riga " + ls_nl + ": aliquota 0 senza Natura (scarto 00400).")
			if ldc_al <> 0 and ls_na <> "" then of_errore(ls_prefisso + "riga " + ls_nl + ": aliquota " + ls_al + " con Natura " + ls_na + " (scarto 00401).")
			if ls_q = "" then
				ldc_q = 1
			else
				ldc_q = of_dec(ls_q)
			end if
			ldc_pu = of_dec(ls_pu)
			ldc_pt = of_dec(ls_pt)
			ldc_somma_pt += ldc_pt
			if of_conta(lo_riga, "ScontoMaggiorazione") > 0 then
				//con sconti o maggiorazioni il conto cambia: la riga non si controlla
				ll_sconti ++
				ldc_portale += ldc_pt
			else
				ldc_calc = ldc_q * ldc_pu
				ldc_portale += ldc_calc
				ldc_diff = abs(ldc_calc - ldc_pt)
				if ldc_diff > ldc_max_diff then ldc_max_diff = ldc_diff
				if ldc_diff > 0.01 then
					of_errore(ls_prefisso + "riga " + ls_nl + ": quantita' x prezzo = " + of_euro(ldc_calc, 4) + " ma PrezzoTotale = " + ls_pt + " (scarto 00423).")
				end if
			end if
			//somma per aliquota e natura, per il riepilogo
			ls_key = string(ldc_al, "0.00") + "|" + ls_na
			lb_trovato = false
			for ll_j = 1 to upperbound(ls_chiavi)
				if ls_chiavi[ll_j] = ls_key then
					ldc_somme[ll_j] += ldc_pt
					lb_trovato = true
					exit
				end if
			next
			if not lb_trovato then
				ll_j = upperbound(ls_chiavi) + 1
				ls_chiavi[ll_j] = ls_key
				ldc_somme[ll_j] = ldc_pt
			end if
		next
		if ll_nl_doppi > 0 then
			if ll_nl_doppi > 10 then ls_nl_doppi += " e altri " + string(ll_nl_doppi - 10)
			of_avviso(ls_prefisso + string(ll_nl_doppi) + " righe con NumeroLinea gia' usato da un'altra riga: " + ls_nl_doppi + ". Lo SdI non scarta, ma i riferimenti alle righe (DDT) diventano ambigui: rifare il file.")
		else
			of_info(ls_prefisso + "numeri di riga (NumeroLinea) tutti diversi.")
		end if
		if ll_sconti > 0 then of_avviso(ls_prefisso + string(ll_sconti) + " righe con sconto o maggiorazione: quantita' x prezzo non controllato su quelle righe.")
		of_info(ls_prefisso + string(ll_n) + " righe: quantita' x prezzo = totale riga (scarto massimo " + of_euro(ldc_max_diff, 6) + ", lo SdI tollera 0,01).")
		//il portale rifa' quantita' x prezzo senza arrotondare e somma
		if abs(ldc_portale - ldc_somma_pt) >= 0.005 then
			of_avviso(ls_prefisso + "il portale dell'Agenzia, rifacendo quantita' x prezzo senza arrotondare, mostrera' righe per " + of_euro(round(ldc_portale, 2), 2) + " invece di " + of_euro(ldc_somma_pt, 2) + ".")
		end if
		of_info(ls_prefisso + "ricalcolo come il portale: " + of_euro(ldc_portale, 6) + " contro " + of_euro(ldc_somma_pt, 2) + " delle righe.")
		//--- 20261215 cassa previdenziale (professionisti): lo SdI somma ImportoContributoCassa all imponibile
		//del riepilogo con la stessa aliquota/natura (00422), come se fosse una riga in piu'
		lo_cassa_l = lo_body.selectNodes("DatiGenerali/DatiGeneraliDocumento/DatiCassaPrevidenziale")
		ll_ncassa = lo_cassa_l.length
		for ll_i = 0 to ll_ncassa - 1
			lo_cassa = lo_cassa_l.item(ll_i)
			ls_al = of_testo(lo_cassa, "AliquotaIVA")
			ls_na = of_testo(lo_cassa, "Natura")
			ldc_al = of_dec(ls_al)
			ldc_cassa = of_dec(of_testo(lo_cassa, "ImportoContributoCassa"))
			if ldc_al = 0 and ls_na = "" then of_errore(ls_prefisso + "cassa previdenziale " + of_testo(lo_cassa, "TipoCassa") + ": aliquota 0 senza Natura (scarto 00400).")
			if ldc_al <> 0 and ls_na <> "" then of_errore(ls_prefisso + "cassa previdenziale " + of_testo(lo_cassa, "TipoCassa") + ": aliquota " + ls_al + " con Natura " + ls_na + " (scarto 00401).")
			ls_key = string(ldc_al, "0.00") + "|" + ls_na
			lb_trovato = false
			for ll_j = 1 to upperbound(ls_chiavi)
				if ls_chiavi[ll_j] = ls_key then
					ldc_somme[ll_j] += ldc_cassa
					lb_trovato = true
					exit
				end if
			next
			if not lb_trovato then
				ll_j = upperbound(ls_chiavi) + 1
				ls_chiavi[ll_j] = ls_key
				ldc_somme[ll_j] = ldc_cassa
			end if
			of_info(ls_prefisso + "cassa previdenziale " + of_testo(lo_cassa, "TipoCassa") + ": contributo " + of_euro(ldc_cassa, 2) + " sommato al riepilogo " + ls_al + "% " + ls_na + ".")
		next

		//--- riepiloghi per aliquota/natura
		ls_riep_chiavi = ls_vuoto
		ldc_riep_al = ldc_vuoto //20261221
		ls_riep_na = ls_vuoto
		ls_riep_rif = ls_vuoto
		ldc_tot_riep = 0
		ldc_bollo_base = 0
		lo_riep = lo_body.selectNodes("DatiBeniServizi/DatiRiepilogo")
		ll_nr = lo_riep.length
		for ll_i = 0 to ll_nr - 1
			lo_r = lo_riep.item(ll_i)
			ls_al = of_testo(lo_r, "AliquotaIVA")
			ls_na = of_testo(lo_r, "Natura")
			ldc_al = of_dec(ls_al)
			ldc_imp = of_dec(of_testo(lo_r, "ImponibileImporto"))
			ldc_iva = of_dec(of_testo(lo_r, "Imposta"))
			ldc_arr = of_dec(of_testo(lo_r, "Arrotondamento"))
			ldc_tot_riep += ldc_imp + ldc_iva
			ls_key = string(ldc_al, "0.00") + "|" + ls_na
			ls_riep_chiavi[ll_i + 1] = ls_key
			ldc_riep_al[ll_i + 1] = ldc_al //20261221 per il controllo del riferimento normativo
			ls_riep_na[ll_i + 1] = ls_na
			ls_riep_rif[ll_i + 1] = of_testo(lo_r, "RiferimentoNormativo")
			if ldc_al = 0 and ls_na = "" then of_errore(ls_prefisso + "riepilogo con aliquota 0 senza Natura (scarto 00429).")
			if ldc_al <> 0 and ls_na <> "" then of_errore(ls_prefisso + "riepilogo con aliquota " + ls_al + " e Natura " + ls_na + " (scarto 00430).")
			ldc_somma = 0
			for ll_j = 1 to upperbound(ls_chiavi)
				if ls_chiavi[ll_j] = ls_key then ldc_somma = ldc_somme[ll_j]
			next
			ldc_diff = ldc_imp - (ldc_somma + ldc_arr)
			if abs(ldc_diff) > 1 then
				of_errore(ls_prefisso + "riepilogo " + ls_al + "% " + ls_na + ": imponibile " + of_euro(ldc_imp, 2) + " ma le righe sommano " + of_euro(ldc_somma, 2) + " (scarto 00422, tolleranza 1 euro).")
			elseif abs(ldc_diff) >= 0.01 then
				of_avviso(ls_prefisso + "riepilogo " + ls_al + "% " + ls_na + ": imponibile " + of_euro(ldc_imp, 2) + ", righe " + of_euro(ldc_somma, 2) + " (differenza " + of_euro(ldc_diff, 2) + ": lo SdI la accetta fino a 1 euro).")
			end if
			if abs(ldc_iva - ldc_imp * ldc_al / 100) > 0.01 then
				of_errore(ls_prefisso + "riepilogo " + ls_al + "%: imposta " + of_euro(ldc_iva, 2) + " invece di " + of_euro(round(ldc_imp * ldc_al / 100, 2), 2) + " (scarto 00421).")
			end if
			//base per il bollo: operazioni senza IVA soggette a bollo
			if left(ls_na, 2) = "N2" or ls_na = "N3.5" or ls_na = "N3.6" or ls_na = "N4" then ldc_bollo_base += ldc_imp
		next
		//ogni aliquota/natura delle righe deve avere il suo riepilogo
		for ll_j = 1 to upperbound(ls_chiavi)
			lb_trovato = false
			for ll_k = 1 to upperbound(ls_riep_chiavi)
				if ls_riep_chiavi[ll_k] = ls_chiavi[ll_j] then lb_trovato = true
			next
			if not lb_trovato then of_errore(ls_prefisso + "manca il riepilogo per aliquota/natura " + of_sostituisci(ls_chiavi[ll_j], "|", " ") + " (scarto 00419).")
		next
		of_info(ls_prefisso + string(ll_nr) + " riepiloghi: imponibile = somma delle righe, imposta = imponibile x aliquota.")

		//--- totale documento e pagamento
		ls_tot_doc = of_testo(lo_body, "DatiGenerali/DatiGeneraliDocumento/ImportoTotaleDocumento")
		if ls_tot_doc <> "" then
			ldc_tot_doc = of_dec(ls_tot_doc)
			if abs(ldc_tot_doc - ldc_tot_riep) > 0.01 then
				of_avviso(ls_prefisso + "ImportoTotaleDocumento " + of_euro(ldc_tot_doc, 2) + " diverso da imponibili + imposte " + of_euro(ldc_tot_riep, 2) + ".")
			end if
			lo_pag = lo_body.selectNodes("DatiPagamento/DettaglioPagamento/ImportoPagamento")
			ll_npag = lo_pag.length
			if ll_npag > 0 then
				ldc_pag = 0
				for ll_j = 0 to ll_npag - 1
					ldc_pag += of_dec(string(lo_pag.item(ll_j).text))
				next
				if abs(ldc_pag - ldc_tot_doc) > 0.01 then
					of_avviso(ls_prefisso + "le scadenze di pagamento sommano " + of_euro(ldc_pag, 2) + " ma il totale documento e' " + of_euro(ldc_tot_doc, 2) + ".")
				end if
			end if
			of_info(ls_prefisso + "totale documento " + of_euro(ldc_tot_doc, 2) + " = imponibili + imposte = pagamenti.")
		end if

		//--- bollo
		ls_bollo = of_testo(lo_body, "DatiGenerali/DatiGeneraliDocumento/DatiBollo/ImportoBollo")
		if ldc_bollo_base > 77.47 and of_conta(lo_body, "DatiGenerali/DatiGeneraliDocumento/DatiBollo") = 0 then
			of_avviso(ls_prefisso + "operazioni senza IVA per " + of_euro(ldc_bollo_base, 2) + " (oltre 77,47) ma nel file non c'e' il bollo.")
		end if
		if ls_bollo <> "" then
			if of_dec(ls_bollo) <> 2 then of_avviso(ls_prefisso + "bollo di " + ls_bollo + " invece di 2.00.")
		end if

		//--- fattura differita: DDT e termine del 15 del mese dopo
		lb_td24 = false
		if ls_tipo = "TD24" then
			lb_td24 = true
			lo_ddt_l = lo_body.selectNodes("DatiGenerali/DatiDDT")
			ll_nddt = lo_ddt_l.length
			if ll_nddt = 0 then
				of_avviso(ls_prefisso + "fattura differita (TD24) senza DDT collegati.")
			else
				for ll_j = 0 to ll_nddt - 1
					lo_ddt = lo_ddt_l.item(ll_j)
					ls_dataddt = of_testo(lo_ddt, "DataDDT")
					ldt_ddt = of_data(ls_dataddt)
					if ldt_ddt > ldt_data then
						of_avviso(ls_prefisso + "DDT " + of_testo(lo_ddt, "NumeroDDT") + " del " + string(ldt_ddt, "dd/mm/yyyy") + " successivo alla fattura.")
					end if
				next
			end if
			if month(ldt_data) = 12 then
				ldt_limite = date(year(ldt_data) + 1, 1, 15)
			else
				ldt_limite = date(year(ldt_data), month(ldt_data) + 1, 15)
			end if
			//20261215 il termine si controlla dopo il database: per una fattura gia' inviata conta la data del primo invio
			of_info(ls_prefisso + "fattura differita: " + string(ll_nddt) + " DDT collegati, termine " + string(ldt_limite, "dd/mm/yyyy") + ".")
		end if

		//--- database: documento, gia' inviata, castelletto
		setnull(ldt_primo_invio)
		ll_id = 0 //20261221 serve anche senza database (riferimento normativo)
		if sqlca.dbhandle() <> 0 then
			ll_id = 0
			if ll_nb = 1 then ll_id = il_id_doc
			if ll_id = 0 then
				ls_num_corto = ls_numero
				if pos(ls_num_corto, "/") > 0 then ls_num_corto = left(ls_num_corto, pos(ls_num_corto, "/") - 1)
				ll_cnt = 0
				setnull(ll_k)
				//20261215 SULTAK: doc + guida (in Nitatron documento + prof_documento)
				select count(*), max(d.doc_id)
				into :ll_cnt, :ll_k
				from dba.doc d join dba.guida g on g.guida_id = d.guida_id
				where (d.doc_numero = :ls_numero or d.doc_numero = :ls_num_corto)
				and d.doc_data = :ldt_data
				and g.tipo_documento_ae = :ls_tipo;
				if sqlca.sqlcode = 0 and ll_cnt = 1 and not isnull(ll_k) then ll_id = ll_k
				if ll_cnt > 1 then of_avviso(ls_prefisso + "nel database ci sono " + string(ll_cnt) + " documenti " + ls_tipo + " n. " + ls_numero + " del " + string(ldt_data, "dd/mm/yyyy") + ": confronto col documento non fatto.")
			end if
			if ll_id > 0 then
				//gia' creata? 20261215 SULTAK: fe_invio la scrive f_crea_fat_e quando crea il file (non l invio);
				//da f_crea_fat_e il controllo gira PRIMA di quella riga, quindi qui contano solo le creazioni precedenti
				ll_cnt = 0
				setnull(ldt_invio)
				setnull(ll_invio)
				select count(*), max(data_ora_invio), max(id_invio_fe), min(data_ora_invio)
				into :ll_cnt, :ldt_invio, :ll_invio, :ldt_primo_invio
				from dba.fe_invio
				where id_documento = :ll_id;
				if sqlca.sqlcode <> 0 or ll_cnt = 0 then setnull(ldt_primo_invio)
				if sqlca.sqlcode = 0 and ll_cnt > 0 then
					ls_data_invio = string(ldt_invio, "dd/mm/yyyy hh:mm")
					if isnull(ls_data_invio) then ls_data_invio = "?"
					of_avviso(ls_prefisso + "il file XML di questa fattura e' gia' stato creato " + string(ll_cnt) + " volte (l'ultima il " + ls_data_invio + ", n. " + string(ll_invio) + "): se era gia' stato inviato e accettato, lo SdI scarta questo come duplicato (00404).")
				end if
				//castelletto IVA del documento
				setnull(ldc_db)
				//20261215 SULTAK: cast_iva (in Nitatron cast_iva_documento); civa_spese = spese del riepilogo (bollo), che il file conta nel totale
				select sum(civa_tot_imp) + sum(civa_tot_iva) + sum(isnull(civa_spese, 0))
				into :ldc_db
				from dba.cast_iva
				where doc_id = :ll_id;
				if sqlca.sqlcode = 0 and not isnull(ldc_db) then
					if abs(ldc_db - ldc_tot_riep) > 0.01 then
						of_avviso(ls_prefisso + "il castelletto IVA del documento dice " + of_euro(ldc_db, 2) + ", il file " + of_euro(ldc_tot_riep, 2) + ".")
					end if
					of_info(ls_prefisso + "confronto col documento nel database (id " + string(ll_id) + "): castelletto " + of_euro(ldc_db, 2) + ", file creati prima " + string(ll_cnt) + ".")
				end if
			else
				of_info(ls_prefisso + "documento non trovato nel database: confronto e controllo dei doppioni non fatti.")
			end if
		end if

		//--- 20261221 riferimento normativo dei riepiloghi (testo unico IVA dal 01/01/2027)
		of_rif_normativo(ls_prefisso, ldt_data, ll_id, ldc_riep_al, ls_riep_na, ls_riep_rif)

		//--- fattura differita: termine del 15 del mese dopo (20261215 spostato qui).
		//Gia' inviata: conta la data del primo invio (fe_invio); se no conta oggi.
		//SULTAK: fe_invio = file creato, quindi conta la prima creazione del file (di solito e' anche il giorno dell invio).
		if lb_td24 then
			if isnull(ldt_primo_invio) then
				if today() > ldt_limite then
					of_avviso(ls_prefisso + "fattura differita del " + string(ldt_data, "dd/mm/yyyy") + ": andava trasmessa entro il " + string(ldt_limite, "dd/mm/yyyy") + ".")
				end if
			else
				if date(ldt_primo_invio) > ldt_limite then
					of_avviso(ls_prefisso + "fattura differita del " + string(ldt_data, "dd/mm/yyyy") + " creata la prima volta il " + string(date(ldt_primo_invio), "dd/mm/yyyy") + ", oltre il termine del " + string(ldt_limite, "dd/mm/yyyy") + ".")
				end if
			end if
		end if
	next
catch (RuntimeError e_dati)
	of_avviso("Controllo dei conti interrotto: " + e_dati.getmessage())
end try
lo_doc.DisconnectObject()
destroy lo_doc
end subroutine

private subroutine of_scrivi_log ();//20261215 rapporto completo in <cartella di Sultak>\CONTROLLO_FE\<nome file>.txt
string ls_nome, ls_dir, ls_amb
long ll_p
integer li_f

ls_nome = is_file
ll_p = LastPos(ls_nome, "\")
if ll_p > 0 then ls_nome = mid(ls_nome, ll_p + 1)
//20261215 SULTAK: il log sta nella cartella di Sultak (f_cartella_sultak, di solito C:\sultak), come VEDI_FE e XSD_FE
ls_amb = f_cartella_sultak()
ls_dir = ls_amb + "\CONTROLLO_FE"
if not DirectoryExists(ls_amb) then CreateDirectory(ls_amb)
if not DirectoryExists(ls_dir) then CreateDirectory(ls_dir)
is_file_log = ls_dir + "\" + ls_nome + ".txt"
li_f = FileOpen(is_file_log, TextMode!, Write!, LockWrite!, Replace!, EncodingUTF8!)
if li_f < 0 then
	is_file_log = ""
	return
end if
FileWriteEx(li_f, "Controllo del " + string(today(), "dd/mm/yyyy") + " " + string(now(), "hh:mm") + "~r~n" + is_file + "~r~nSchema: " + is_file_xsd + "~r~n~r~n")
is_file_log = ""   //nel file non serve il rimando a se stesso
FileWriteEx(li_f, of_rapporto(0))
FileClose(li_f)
is_file_log = ls_dir + "\" + ls_nome + ".txt"
end subroutine

private subroutine of_rif_normativo (string as_prefisso, date adt_data, long al_id, decimal adc_al[], string as_na[], string as_rif[]);//20261221 testo unico IVA (D.Lgs. 10/2026): RiferimentoNormativo di ogni riepilogo.
//Il codice IVA del riepilogo si ricava dal castelletto del documento (SULTAK: cast_iva -> iva, stessa aliquota e Natura).
//Dal 01/01/2027 deve essere iva.iva_des_2027: se e' iva_des (testo fino al 2026) o un altro testo -> avviso.
//Documento non trovato nel db (o colonna iva_des_2027 assente): dal 2027 avviso se il testo cita DPR 633/72,
//DL 331/93 o L. 190/2014 senza il D.Lgs. 10/2026. Fino al 2026: avviso se il testo cita il D.Lgs. 10/2026.
//Solo AVVISI: lo SdI non controlla il testo del riferimento normativo, il file passa lo stesso.
string ls_sql, ls_rif, ls_na, ls_cosa, ls_cod, ls_vec, ls_new, ls_nat, ls_trovati
string ls_c_cod[], ls_c_vec[], ls_c_new[], ls_c_na[]
decimal ldc_al, ldc_a
decimal ldc_c_al[]
long ll_i, ll_n, ll_j, ll_nc, ll_contr
integer li_esito //0 = nessun codice, 1 = testo 2027 giusto, 2 = codice senza testo 2027, 3 = testo fino al 2026, 4 = altro testo
string ls_esito_cod, ls_esito_new
boolean lb_2027, lb_db

lb_2027 = (adt_data >= date(2027, 1, 1))
ll_n = upperbound(as_rif)
if ll_n = 0 then return

//codici IVA del documento (solo per le fatture dal 2027)
lb_db = false
ll_nc = 0
if lb_2027 and al_id > 0 and sqlca.dbhandle() <> 0 then
	//SQL dinamica: sui db senza la colonna iva_des_2027 l OPEN fallisce e resta il controllo sul testo
	ls_sql = "select distinct trim(t.iva_codice), trim(coalesce(t.iva_des, '')), trim(coalesce(t.iva_des_2027, '')), trim(coalesce(t.natura, '')), t.iva_aliquota " + &
	         "from dba.cast_iva c join dba.iva t on t.iva_id = c.iva_id where c.doc_id = " + string(al_id)
	DECLARE lc_rif_iva DYNAMIC CURSOR FOR SQLSA ;
	PREPARE SQLSA FROM :ls_sql ;
	OPEN DYNAMIC lc_rif_iva ;
	if sqlca.sqlcode = 0 then
		do while true
			FETCH lc_rif_iva INTO :ls_cod, :ls_vec, :ls_new, :ls_nat, :ldc_a ;
			if sqlca.sqlcode <> 0 then exit
			if isnull(ls_cod) then ls_cod = ""
			if isnull(ls_vec) then ls_vec = ""
			if isnull(ls_new) then ls_new = ""
			if isnull(ls_nat) then ls_nat = ""
			if isnull(ldc_a) then ldc_a = 0
			ll_nc ++
			ls_c_cod[ll_nc] = ls_cod
			ls_c_vec[ll_nc] = ls_vec
			ls_c_new[ll_nc] = ls_new
			ls_c_na[ll_nc] = ls_nat
			ldc_c_al[ll_nc] = ldc_a
		loop
		CLOSE lc_rif_iva ;
		if ll_nc > 0 then lb_db = true
	end if
end if

ll_contr = 0
for ll_i = 1 to ll_n
	ls_rif = as_rif[ll_i]
	ls_na = as_na[ll_i]
	ldc_al = adc_al[ll_i]
	if isnull(ls_rif) then ls_rif = ""
	if isnull(ls_na) then ls_na = ""
	if isnull(ldc_al) then ldc_al = 0
	ls_rif = trim(ls_rif)
	ls_na = trim(ls_na)
	ls_cosa = as_prefisso + "riepilogo " + string(ldc_al, "0.00") + "%"
	if ls_na <> "" then ls_cosa += " " + ls_na

	if ls_rif = "" then
		if ls_na <> "" then of_avviso(ls_cosa + ": manca il riferimento normativo (operazione senza IVA).")
		continue
	end if

	//fino al 31/12/2026: il testo unico non vale ancora
	if not lb_2027 then
		if pos(ls_rif, "10/2026") > 0 then
			of_avviso(ls_cosa + ": fattura del " + string(adt_data, "dd/mm/yyyy") + " con il riferimento del testo unico IVA, che vale dal 01/01/2027 (" + ls_rif + ").")
		end if
		ll_contr ++
		continue
	end if

	//dal 01/01/2027, col codice IVA del documento
	li_esito = 0
	ls_trovati = ""
	ls_esito_cod = ""
	ls_esito_new = ""
	if lb_db then
		for ll_j = 1 to ll_nc
			if ldc_c_al[ll_j] <> ldc_al or ls_c_na[ll_j] <> ls_na then continue
			if ls_trovati <> "" then ls_trovati += ", "
			ls_trovati += ls_c_cod[ll_j]
			if ls_c_new[ll_j] <> "" and ls_c_new[ll_j] = ls_rif then
				li_esito = 1
				ls_esito_cod = ls_c_cod[ll_j]
				exit
			end if
			if ls_c_new[ll_j] = "" and ls_c_vec[ll_j] = ls_rif then
				if li_esito = 0 or li_esito = 4 then
					li_esito = 2
					ls_esito_cod = ls_c_cod[ll_j]
				end if
			elseif ls_c_vec[ll_j] = ls_rif then
				if li_esito = 0 or li_esito = 4 then
					li_esito = 3
					ls_esito_cod = ls_c_cod[ll_j]
					ls_esito_new = ls_c_new[ll_j]
				end if
			elseif li_esito = 0 then
				li_esito = 4
				ls_esito_cod = ls_c_cod[ll_j]
				ls_esito_new = ls_c_new[ll_j]
			end if
		next
	end if

	choose case li_esito
		case 1
			//testo giusto: resta da vedere che il testo 2027 nella tabella IVA non citi ancora le norme vecchie
			if of_rif_vecchio(ls_rif) then
				of_avviso(ls_cosa + ": il testo 2027 del codice IVA " + ls_esito_cod + " nella tabella IVA cita ancora la norma vecchia (" + ls_rif + ").")
			end if
		case 2
			//codice senza testo 2027: f_crea_fat_e ha usato quello fino al 2026 (con Natura lo ha chiesto)
			if ls_na <> "" then
				of_avviso(ls_cosa + ": il codice IVA " + ls_esito_cod + " non ha il testo 2027 nella tabella IVA (IVA_DES_2027): nel file c'e' il riferimento fino al 2026 (" + ls_rif + ").")
			end if
		case 3
			of_avviso(ls_cosa + ": nel file c'e' il riferimento fino al 2026 del codice IVA " + ls_esito_cod + " (" + ls_rif + ") invece di quello del testo unico (" + ls_esito_new + ").")
		case 4
			if ls_esito_new <> "" then
				of_avviso(ls_cosa + ": il riferimento normativo (" + ls_rif + ") non e' quello del codice IVA " + ls_trovati + " nella tabella IVA (" + ls_esito_new + ").")
			else
				of_avviso(ls_cosa + ": il riferimento normativo (" + ls_rif + ") non e' quello del codice IVA " + ls_trovati + " nella tabella IVA.")
			end if
		case else
			//codice IVA non trovato: si guarda solo il testo
			if ls_na <> "" and of_rif_vecchio(ls_rif) then
				of_avviso(ls_cosa + ": fattura del " + string(adt_data, "dd/mm/yyyy") + " con il riferimento normativo fino al 2026 (" + ls_rif + "): dal 01/01/2027 vale il testo unico IVA (D.Lgs. 10/2026).")
			end if
	end choose
	ll_contr ++
next

if ll_contr > 0 then
	if not lb_2027 then
		of_info(as_prefisso + "riferimento normativo: " + string(ll_contr) + " riepiloghi, nessun testo unico IVA prima del 2027.")
	elseif lb_db then
		of_info(as_prefisso + "riferimento normativo: " + string(ll_contr) + " riepiloghi confrontati con il testo 2027 dei codici IVA del documento (tabella IVA).")
	else
		of_info(as_prefisso + "riferimento normativo: " + string(ll_contr) + " riepiloghi, controllato solo il testo (codici IVA del documento non letti dal database).")
	end if
end if
end subroutine

private function boolean of_rif_vecchio (string as_rif);//20261221 il riferimento normativo cita le norme sostituite dal testo unico IVA (e non il D.Lgs. 10/2026)?
string ls_r

if isnull(as_rif) then return false
ls_r = upper(as_rif)
if pos(ls_r, "10/2026") > 0 then return false
if pos(ls_r, "633/7") > 0 then return true    //DPR 633/72
if pos(ls_r, "633/19") > 0 then return true   //DPR 633/1972
if pos(ls_r, "DPR 633") > 0 then return true
if pos(ls_r, "D.P.R. 633") > 0 then return true
if pos(ls_r, "331/93") > 0 then return true   //DL 331/93
if pos(ls_r, "331/1993") > 0 then return true
if pos(ls_r, "190/2014") > 0 then return true //forfettario L. 190/2014
if pos(ls_r, "190/14") > 0 then return true
return false
end function

on n_controlla_fat_e.create
call super::create
TriggerEvent( this, "constructor" )
end on

on n_controlla_fat_e.destroy
TriggerEvent( this, "destructor" )
call super::destroy
end on
