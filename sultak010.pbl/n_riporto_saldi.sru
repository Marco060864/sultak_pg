forward
global type n_riporto_saldi from nonvisualobject
end type
end forward

global type n_riporto_saldi from nonvisualobject
end type
global n_riporto_saldi n_riporto_saldi

type variables
//20270101 (richiesta utente) RIPORTO DEI SALDI A INIZIO ANNO. Si usa da w_riporto_saldi, script 27_01.
//Saldi di fino + calo per conto, metallo e tipo partita fino a id_a -> documenti di apertura al giorno dopo (id_ap).
//I movimenti vecchi NON si cancellano: val_base.data_inizio_saldi passa a id_ap e la data entra in inizio_saldi.
//Legato e saldi in euro esclusi. Nessun messaggio a video: errori in is_err, avvisi in of_avvisi().
//TUTTO O NIENTE: un solo commit alla fine di of_esegui / of_annulla.
//Documenti di apertura: data_doc_originale piena, doc_num_prog NEGATIVO (non entrano nella numerazione),
//righe con chius_forzata = 'S' (non compaiono fra quelle da derivare o fatturare).
//Riga aperta da una partita: rdoc_id_riga_madre = riga originale con no_evasione = 'S' (solo riferimento).
public:
date id_da, id_a, id_ap
boolean ib_gia_fatto = false
boolean ib_partite = false
string is_err = ""
long il_documenti = 0
long il_righe = 0
long il_scarichi = 0
decimal idc_soglia = 0.5
datastore ids_saldi, ids_mappa
private:
string is_avv[]
decimal idc_chiusa = 0.1
long il_val_id, il_iva_id, il_um_id
end variables

forward prototypes
public function integer of_prepara (date adt_da, date adt_a)
public function integer of_esegui ()
public function integer of_annulla (date adt_ap)
public function integer of_controlla ()
public function string of_avvisi (integer ai_max)
public function long of_num_avvisi ()
private subroutine of_avviso (string as_testo)
private function integer of_mappa ()
private function long of_registro (long al_guida)
private function long of_documento (long al_conto, long al_guida, long al_reg, string as_numero, date adt_orig, ref long al_prog)
private function integer of_riga (long al_doc, long al_num, long al_caus, long al_art, long al_tit, long al_um, long al_mag, decimal adc_peso, decimal adc_calo, string as_des, long al_madre, ref long al_id_riga)
private function integer of_saldo (long al_riga)
end prototypes

public function integer of_prepara (date adt_da, date adt_a);//legge i saldi e propone causali e guide. 1 = ok, -1 = errore in is_err
long ll_n, ll_vuoto
string ls_vuoto[], ls_test, ls_nome
date ldt_test
decimal ldc_test

is_err = ""
is_avv = ls_vuoto
il_documenti = 0
il_righe = 0
il_scarichi = 0
id_a = adt_a
id_ap = relativedate(adt_a, 1)

setnull(ll_n)
select count(*) into :ll_n from dba.inizio_saldi where data_inizio = :id_ap and riporto = 'S';
if sqlca.sqlcode <> 0 then
	is_err = "Manca la tabella inizio_saldi: eseguire prima lo script 27_01.~r~n" + sqlca.sqlerrtext
	return -1
end if
ib_gia_fatto = (ll_n > 0)

ll_n = 0
select count(*) into :ll_n from dba.esercizio where ese_data_inizio <= :id_ap and ese_data_fine >= :id_ap;
if isnull(ll_n) or ll_n = 0 then
	is_err = "Non c'e' l'esercizio che contiene il " + string(id_ap, "dd/mm/yyyy") + ": crearlo con i suoi registri (Registri per Esercizio)."
	return -1
end if

if isnull(adt_da) then
	id_da = f_trova_data_inizio_saldi(adt_a)
else
	id_da = adt_da
end if
if id_da > id_a then
	is_err = "La data di inizio (" + string(id_da, "dd/mm/yyyy") + ") e' dopo quella dei saldi."
	return -1
end if

select attiva_partite, par_chiusa_residuo, val_id, iva_id
into :ls_test, :ldc_test, :il_val_id, :il_iva_id
from dba.val_base;
ib_partite = (ls_test = "S")
if ldc_test > 0 then idc_chiusa = ldc_test
setnull(il_um_id)
select min(um_id) into :il_um_id from dba.u_misura where upper(trim(um_codice)) = 'GR';
if isnull(il_um_id) then
	select min(um_id) into :il_um_id from dba.u_misura where upper(trim(um_codice)) = 'G';
end if

if isvalid(ids_saldi) then destroy ids_saldi
ids_saldi = create datastore
ids_saldi.dataobject = "d_riporto_saldi"
ids_saldi.settransobject(sqlca)
if ids_saldi.retrieve(id_da, id_a) < 0 then
	is_err = "Lettura dei saldi non riuscita. " + sqlca.sqlerrtext
	return -1
end if

ll_n = 0
select count(*) into :ll_n
from dba.rdoc r, dba.doc d, dba.causale c
where d.doc_id = r.rdoc_doc_id and c.caus_id = r.causale_id
and c.caus_clfo_fino in ('+', '-') and r.tit_id is null and r.rdoc_peso > 0
and d.doc_data >= :id_da and d.doc_data <= :id_a;
if ll_n > 0 then of_avviso(string(ll_n) + " righe con peso ma senza titolo: non hanno metallo e non sono nei saldi.")

return of_mappa()
end function

public function integer of_esegui ();//crea le aperture dei saldi con riporta = 'S'. 1 = ok, -1 = errore e database com'era
long ll_i, ll_n
date ldt_vecchia
string ls_cod

is_err = ""
il_documenti = 0
il_righe = 0
il_scarichi = 0
if f_sola_consultazione(false) then
	is_err = "Licenza in sola consultazione: il riporto non si puo' fare."
	return -1
end if
if ib_gia_fatto then
	is_err = "Il riporto al " + string(id_ap, "dd/mm/yyyy") + " e' gia' stato fatto: prima va annullato."
	return -1
end if
//ogni combinazione usata deve avere causale e guida
for ll_i = 1 to ids_mappa.rowcount()
	if ids_mappa.getitemnumber(ll_i, "n_saldi") > 0 then
		if isnull(ids_mappa.getitemnumber(ll_i, "causale_id")) or isnull(ids_mappa.getitemnumber(ll_i, "guida_id")) then
			is_err = "Scegliere causale e guida per il tipo partita " + ids_mappa.getitemstring(ll_i, "tipo") + &
				", saldo " + ids_mappa.getitemstring(ll_i, "segno") + "."
			return -1
		end if
	end if
next

for ll_i = 1 to ids_saldi.rowcount()
	if ids_saldi.getitemstring(ll_i, "riporta") = "S" then
		if of_saldo(ll_i) <> 1 then
			rollback;
			il_documenti = 0
			il_righe = 0
			il_scarichi = 0
			return -1
		end if
	end if
next

//date di inizio saldi: quella che c'era (se manca in tabella) e la nuova
setnull(ldt_vecchia)
select data_inizio_saldi into :ldt_vecchia from dba.val_base;
if not isnull(ldt_vecchia) then
	ll_n = 0
	select count(*) into :ll_n from dba.inizio_saldi where data_inizio = :ldt_vecchia;
	if ll_n = 0 then
		insert into dba.inizio_saldi (data_inizio, riporto, data_ora) values (:ldt_vecchia, 'N', current timestamp);
		if sqlca.sqlcode <> 0 then goto errore
	end if
end if
delete from dba.inizio_saldi where data_inizio = :id_ap;
if sqlca.sqlcode < 0 then goto errore
insert into dba.inizio_saldi (data_inizio, riporto, data_ora) values (:id_ap, 'S', current timestamp);
if sqlca.sqlcode <> 0 then goto errore
update dba.val_base set data_inizio_saldi = :id_ap;
if sqlca.sqlcode <> 0 then goto errore

//i saldi ricalcolati dalle aperture devono tornare, se no non si conferma niente
if of_controlla() <> 1 then
	rollback;
	return -1
end if
commit;
if sqlca.sqlcode <> 0 then goto errore
ib_gia_fatto = true
return 1

errore:
is_err = sqlca.sqlerrtext
if isnull(is_err) or is_err = "" then is_err = "Errore nell'aggiornamento delle date di inizio saldi."
rollback;
return -1
end function

public function integer of_annulla (date adt_ap);//toglie le aperture create dal riporto alla data e rimette la data di inizio saldi di prima.
//Gli scarichi spostati sulle aperture tornano sulla partita originale. 1 = ok, -1 = errore, database com'era
long ll_n
date ldt_prima

is_err = ""
if f_sola_consultazione(false) then
	is_err = "Licenza in sola consultazione: il riporto non si puo' annullare."
	return -1
end if
ll_n = 0
select count(*) into :ll_n from dba.inizio_saldi where data_inizio = :adt_ap and riporto = 'S';
if ll_n = 0 or isnull(ll_n) then
	is_err = "Al " + string(adt_ap, "dd/mm/yyyy") + " non risulta nessun riporto."
	return -1
end if
ll_n = 0
select count(*) into :ll_n from dba.inizio_saldi where data_inizio > :adt_ap and riporto = 'S';
if ll_n > 0 then
	is_err = "C'e' un riporto piu' recente: annullare prima quello."
	return -1
end if
//aperture senza partita originale gia' scaricate: non si saprebbe dove rimettere lo scarico
ll_n = 0
select count(*) into :ll_n
from dba.partita_scarico s, dba.rdoc r, dba.doc d
where s.id_apertura = r.rdoc_id and r.rdoc_doc_id = d.doc_id
and d.doc_data = :adt_ap and d.data_doc_originale is not null and d.doc_num_prog < 0
and r.rdoc_id_riga_madre is null;
if ll_n > 0 then
	is_err = string(ll_n) + " scarichi usano aperture SALDO (senza partita originale): toglierli prima di annullare il riporto."
	return -1
end if

update dba.partita_scarico
set id_apertura = (select r.rdoc_id_riga_madre from dba.rdoc r where r.rdoc_id = partita_scarico.id_apertura)
where id_apertura in (select r.rdoc_id from dba.rdoc r, dba.doc d
	where r.rdoc_doc_id = d.doc_id and d.doc_data = :adt_ap and d.data_doc_originale is not null and d.doc_num_prog < 0);
if sqlca.sqlcode < 0 then goto errore
delete from dba.rdoc where rdoc_doc_id in (select doc_id from dba.doc
	where doc_data = :adt_ap and data_doc_originale is not null and doc_num_prog < 0);
if sqlca.sqlcode < 0 then goto errore
delete from dba.doc where doc_data = :adt_ap and data_doc_originale is not null and doc_num_prog < 0;
if sqlca.sqlcode < 0 then goto errore
delete from dba.inizio_saldi where data_inizio = :adt_ap;
if sqlca.sqlcode < 0 then goto errore
setnull(ldt_prima)
select max(data_inizio) into :ldt_prima from dba.inizio_saldi;
update dba.val_base set data_inizio_saldi = :ldt_prima;
if sqlca.sqlcode < 0 then goto errore
commit;
if sqlca.sqlcode <> 0 then goto errore
ib_gia_fatto = false
return 1

errore:
is_err = sqlca.sqlerrtext
if isnull(is_err) or is_err = "" then is_err = "Annullamento non riuscito."
rollback;
return -1
end function

public function integer of_controlla ();//ricalcola i saldi delle sole aperture con la stessa query e li confronta con quelli da riportare
datastore lds_nuovi
long ll_i, ll_r, ll_usate
string ls_cerca
decimal ldc_prima, ldc_dopo

lds_nuovi = create datastore
lds_nuovi.dataobject = "d_riporto_saldi_aperture"
lds_nuovi.settransobject(sqlca)
if lds_nuovi.retrieve(id_ap) < 0 then
	is_err = "Controllo dei saldi non riuscito. " + sqlca.sqlerrtext
	destroy lds_nuovi
	return -1
end if
ll_usate = 0
for ll_i = 1 to ids_saldi.rowcount()
	if ids_saldi.getitemstring(ll_i, "riporta") <> "S" then continue
	ldc_prima = ids_saldi.getitemdecimal(ll_i, "saldo")
	ls_cerca = "conto_id=" + string(ids_saldi.getitemnumber(ll_i, "conto_id")) + &
		" and met_id=" + string(ids_saldi.getitemnumber(ll_i, "met_id")) + &
		" and tipo='" + ids_saldi.getitemstring(ll_i, "tipo") + "'"
	ll_r = lds_nuovi.find(ls_cerca, 1, lds_nuovi.rowcount())
	ldc_dopo = 0
	if ll_r > 0 then
		ldc_dopo = lds_nuovi.getitemdecimal(ll_r, "saldo")
		ll_usate ++
	end if
	if abs(ldc_prima - ldc_dopo) > 0.11 then
		is_err = "Il saldo riportato non torna per " + ids_saldi.getitemstring(ll_i, "conto_codice") + " " + &
			ids_saldi.getitemstring(ll_i, "met_metallo") + ": " + string(ldc_prima, "#,##0.00") + &
			" al " + string(id_a, "dd/mm/yyyy") + ", " + string(ldc_dopo, "#,##0.00") + " riportato. Nessun documento creato."
		destroy lds_nuovi
		return -1
	end if
next
if ll_usate <> lds_nuovi.rowcount() then
	is_err = "Ci sono aperture in piu' rispetto ai saldi da riportare. Nessun documento creato."
	destroy lds_nuovi
	return -1
end if
destroy lds_nuovi
return 1
end function

public function string of_avvisi (integer ai_max);string ls_ret
long ll_i

ls_ret = ""
for ll_i = 1 to upperbound(is_avv)
	if ai_max > 0 and ll_i > ai_max then
		ls_ret += "... e altri " + string(upperbound(is_avv) - ai_max)
		exit
	end if
	ls_ret += "- " + is_avv[ll_i] + "~r~n"
next
return ls_ret
end function

public function long of_num_avvisi ();return upperbound(is_avv)
end function

private subroutine of_avviso (string as_testo);if isnull(as_testo) then return
is_avv[upperbound(is_avv) + 1] = as_testo
end subroutine

private function integer of_mappa ();//una riga per ogni combinazione tipo partita + verso + segno del saldo, con causale e guida proposte.
//verso '+' = conto cliente (apre con C +, scarica con S -); '-' = fornitore (apre con C -, scarica con S +)
long ll_i, ll_r, ll_caus, ll_guida, ll_n
string ls_tipo, ls_verso, ls_segno, ls_cs, ls_guida
decimal ldc_saldo

if isvalid(ids_mappa) then destroy ids_mappa
ids_mappa = create datastore
ids_mappa.dataobject = "d_riporto_mappa"

for ll_i = 1 to ids_saldi.rowcount()
	ldc_saldo = ids_saldi.getitemdecimal(ll_i, "saldo")
	if isnull(ldc_saldo) then ldc_saldo = 0
	ls_tipo = ids_saldi.getitemstring(ll_i, "tipo")
	if isnull(ls_tipo) then ls_tipo = ""
	ls_verso = "+"
	if ids_saldi.getitemnumber(ll_i, "n_forn") > ids_saldi.getitemnumber(ll_i, "n_righe") - ids_saldi.getitemnumber(ll_i, "n_forn") then ls_verso = "-"
	ids_saldi.setitem(ll_i, "verso", ls_verso)
	if abs(ldc_saldo) < idc_soglia then
		ids_saldi.setitem(ll_i, "riporta", "N")
		continue
	end if
	ids_saldi.setitem(ll_i, "riporta", "S")
	if ids_saldi.getitemnumber(ll_i, "n_forn") > 0 and ids_saldi.getitemnumber(ll_i, "n_forn") < ids_saldi.getitemnumber(ll_i, "n_righe") then
		of_avviso(ids_saldi.getitemstring(ll_i, "conto_codice") + " " + ids_saldi.getitemstring(ll_i, "met_metallo") + &
			": movimenti sia da cliente sia da fornitore, riportato il saldo netto.")
	end if
	ls_segno = "+"
	if ldc_saldo < 0 then ls_segno = "-"
	ll_r = ids_mappa.find("tipo='" + ls_tipo + "' and verso='" + ls_verso + "' and segno='" + ls_segno + "'", 1, ids_mappa.rowcount())
	if ll_r > 0 then
		ids_mappa.setitem(ll_r, "n_saldi", ids_mappa.getitemnumber(ll_r, "n_saldi") + 1)
		continue
	end if

	//causale: apertura (C) se il segno e' quello del verso, altrimenti scarico (S)
	ls_cs = "C"
	if ls_segno <> ls_verso then ls_cs = "S"
	setnull(ll_caus)
	select top 1 c.caus_id, (select count(*) from dba.rdoc r where r.causale_id = c.caus_id) n
	into :ll_caus, :ll_n
	from dba.causale c
	where isnull(c.caus_partita, '') = :ls_tipo and c.caus_clfo_fino = :ls_segno and c.caus_c_s = :ls_cs
	order by n desc, caus_id;
	if sqlca.sqlcode <> 0 then setnull(ll_caus)
	if isnull(ll_caus) then
		select top 1 c.caus_id, (select count(*) from dba.rdoc r where r.causale_id = c.caus_id) n
		into :ll_caus, :ll_n
		from dba.causale c
		where isnull(c.caus_partita, '') = :ls_tipo and c.caus_clfo_fino = :ls_segno
		order by n desc, caus_id;
		if sqlca.sqlcode <> 0 then setnull(ll_caus)
	end if

	//guida: quelle fatte apposta (script 27_01: RIPCL clienti, RIPFO fornitori), poi quella del carico base, poi quella della causale
	ls_guida = "RIPCL"
	if ls_verso = "-" then ls_guida = "RIPFO"
	setnull(ll_guida)
	select min(guida_id) into :ll_guida from dba.guida where upper(trim(guida_codice)) = :ls_guida;
	if not isnull(ll_guida) then
		if isnull(of_registro(ll_guida)) then setnull(ll_guida)
	end if
	if isnull(ll_guida) then
		select min(guida_id) into :ll_guida from dba.guida
		where (upper(guida_codice) like 'CB%' or upper(guida_codice) like 'CARBA%');
		if not isnull(ll_guida) then
			if isnull(of_registro(ll_guida)) then setnull(ll_guida)
		end if
	end if
	if isnull(ll_guida) then
		select min(guida_id) into :ll_guida from dba.guida where guida_caus_id = :ll_caus;
	end if

	ll_r = ids_mappa.insertrow(0)
	ids_mappa.setitem(ll_r, "tipo", ls_tipo)
	ids_mappa.setitem(ll_r, "verso", ls_verso)
	ids_mappa.setitem(ll_r, "segno", ls_segno)
	ids_mappa.setitem(ll_r, "causale_id", ll_caus)
	ids_mappa.setitem(ll_r, "guida_id", ll_guida)
	ids_mappa.setitem(ll_r, "n_saldi", 1)
next
return 1
end function

private function long of_registro (long al_guida);//registro della guida nell'esercizio della data di apertura, null se non c'e'
string ls_reg, ls_tipo
integer li_num
long ll_reg

setnull(ll_reg)
ls_reg = ""
select guida_reg_id into :ls_reg from dba.guida where guida_id = :al_guida;
if isnull(ls_reg) then return ll_reg
ls_reg = trim(ls_reg)
if len(ls_reg) < 3 then return ll_reg
ls_tipo = left(ls_reg, 2)
li_num = integer(mid(ls_reg, 3))
select min(reg_id) into :ll_reg
from dba.registro, dba.esercizio
where reg_tipo = :ls_tipo and reg_numero = :li_num and reg_ese_id = ese_id
and ese_data_inizio <= :id_ap and ese_data_fine >= :id_ap;
return ll_reg
end function

private function long of_documento (long al_conto, long al_guida, long al_reg, string as_numero, date adt_orig, ref long al_prog);//testata di apertura: la riusa se questo riporto l'ha gia' creata (stesso conto, guida, numero e data originale).
//ritorna doc_id, -1 se errore. al_prog = ultima riga usata
long ll_doc, ll_num

as_numero = left(as_numero, 16)
setnull(ll_doc)
select min(doc_id) into :ll_doc from dba.doc
where doc_conto_id = :al_conto and guida_id = :al_guida and reg_id = :al_reg and doc_data = :id_ap
and doc_numero = :as_numero and data_doc_originale = :adt_orig and doc_num_prog < 0;
if ll_doc > 0 then
	select max(rdoc_numero) into :al_prog from dba.rdoc where rdoc_doc_id = :ll_doc;
	if isnull(al_prog) then al_prog = 0
	return ll_doc
end if
al_prog = 0
setnull(ll_num)
select min(doc_num_prog) into :ll_num from dba.doc where reg_id = :al_reg and doc_num_prog < 0;
if isnull(ll_num) then ll_num = 0
ll_num = ll_num - 1
insert into dba.doc (doc_num_prog, doc_data_prog, doc_numero, doc_data, doc_conto_id, reg_id, val_id, guida_id,
	nota, chius_forzata, cambio, data_doc_originale)
values (:ll_num, :id_ap, :as_numero, :id_ap, :al_conto, :al_reg, :il_val_id, :al_guida,
	'Riporto saldi', 'S', 1, :adt_orig);
if sqlca.sqlcode <> 0 then
	is_err = "Documento di apertura " + as_numero + ": " + sqlca.sqlerrtext
	return -1
end if
setnull(ll_doc)
select @@identity into :ll_doc from dummy;
if isnull(ll_doc) or ll_doc <= 0 then
	is_err = "Identificativo del documento di apertura non ricevuto. " + sqlca.sqlerrtext
	return -1
end if
il_documenti ++
return ll_doc
end function

private function integer of_riga (long al_doc, long al_num, long al_caus, long al_art, long al_tit, long al_um, long al_mag, decimal adc_peso, decimal adc_calo, string as_des, long al_madre, ref long al_id_riga);decimal ldc_fino
string ls_no_evasione

ldc_fino = round(adc_peso * adc_calo / 1000, 2)
setnull(ls_no_evasione)
if al_madre > 0 then ls_no_evasione = "S"
insert into dba.rdoc (rdoc_doc_id, rdoc_numero, rdoc_art_id, tit_id, rdoc_peso, rdoc_qta, um_id, mag_id, causale_id,
	rdoc_calo, iva_id, rdoc_descrizione, finoecalo, chius_forzata, rdoc_id_riga_madre, no_evasione)
values (:al_doc, :al_num, :al_art, :al_tit, :adc_peso, 0, :al_um, :al_mag, :al_caus,
	:adc_calo, :il_iva_id, :as_des, :ldc_fino, 'S', :al_madre, :ls_no_evasione);
if sqlca.sqlcode <> 0 then
	is_err = "Riga di apertura: " + sqlca.sqlerrtext
	return -1
end if
setnull(al_id_riga)
select @@identity into :al_id_riga from dummy;
if isnull(al_id_riga) or al_id_riga <= 0 then
	is_err = "Identificativo della riga di apertura non ricevuto. " + sqlca.sqlerrtext
	return -1
end if
il_righe ++
return 1
end function

private function integer of_saldo (long al_riga);//documenti di apertura di un saldo: prima le partite ancora aperte (dalla piu' recente: gli scarichi
//consumano le piu' vecchie), poi una riga SALDO per quello che resta
datastore lds_part
long ll_conto, ll_met, ll_caus, ll_guida, ll_reg, ll_mag, ll_m, ll_i, ll_n, ll_doc, ll_prog, ll_id_riga, ll_id_old
long ll_art, ll_tit, ll_um, ll_null
string ls_tipo, ls_verso, ls_segno, ls_cs, ls_chi, ls_des
decimal ldc_resta, ldc_residuo, ldc_quota, ldc_peso, ldc_calo, ldc_lasciate, ldc_titolo, ldc_da_dare, ldc_dopo, ldc_q[]
date ldt_orig

setnull(ll_null)
ll_conto = ids_saldi.getitemnumber(al_riga, "conto_id")
ll_met = ids_saldi.getitemnumber(al_riga, "met_id")
ls_tipo = ids_saldi.getitemstring(al_riga, "tipo")
ls_verso = ids_saldi.getitemstring(al_riga, "verso")
ldc_resta = ids_saldi.getitemdecimal(al_riga, "saldo")
ls_segno = "+"
if ldc_resta < 0 then ls_segno = "-"
ldc_resta = round(abs(ldc_resta), 2)
ls_chi = ids_saldi.getitemstring(al_riga, "conto_codice") + " " + ids_saldi.getitemstring(al_riga, "met_metallo") + " " + ls_tipo

ll_m = ids_mappa.find("tipo='" + ls_tipo + "' and verso='" + ls_verso + "' and segno='" + ls_segno + "'", 1, ids_mappa.rowcount())
if ll_m <= 0 then
	is_err = "Causale non trovata per " + ls_chi
	return -1
end if
ll_caus = ids_mappa.getitemnumber(ll_m, "causale_id")
ll_guida = ids_mappa.getitemnumber(ll_m, "guida_id")
ll_reg = of_registro(ll_guida)
if isnull(ll_reg) then
	is_err = "La guida scelta per " + ls_tipo + " " + ls_segno + " non ha il registro nell'esercizio del " + &
		string(id_ap, "dd/mm/yyyy") + ": crearlo in Registri per Esercizio."
	return -1
end if
//la causale scelta deve dare al saldo lo stesso segno
ls_des = ""
select isnull(caus_clfo_fino, ''), isnull(caus_c_s, '') into :ls_des, :ls_cs from dba.causale where caus_id = :ll_caus and isnull(caus_partita, '') = :ls_tipo;
if sqlca.sqlcode <> 0 or trim(ls_des) <> ls_segno then
	is_err = "La causale scelta per " + ls_tipo + " " + ls_segno + " ha un tipo partita o un segno diverso."
	return -1
end if
setnull(ll_mag)
select guida_id_magazzino into :ll_mag from dba.guida where guida_id = :ll_guida;
if isnull(ll_mag) then
	select min(maga_id) into :ll_mag from dba.magazzino;
end if

//--- 1) partite aperte
if ib_partite and ls_cs = "C" then
	lds_part = create datastore
	lds_part.dataobject = "d_riporto_partite"
	lds_part.settransobject(sqlca)
	ll_n = lds_part.retrieve(ll_conto, ll_met, ls_tipo, ls_segno, id_da, id_a)
	if ll_n < 0 then
		is_err = "Lettura delle partite di " + ls_chi + ": " + sqlca.sqlerrtext
		destroy lds_part
		return -1
	end if
	ldc_lasciate = 0
	//se le partite superano il saldo: prima si copre quello che i documenti del periodo nuovo hanno gia' scaricato,
	//poi il resto va alle partite dalla piu' recente
	ldc_da_dare = ldc_resta
	for ll_i = 1 to ll_n
		ldc_q[ll_i] = 0
		ldc_residuo = round(lds_part.getitemdecimal(ll_i, "residuo"), 2)
		if isnull(ldc_residuo) or ldc_residuo <= idc_chiusa then continue
		ldc_dopo = round(lds_part.getitemdecimal(ll_i, "dopo"), 2)
		if isnull(ldc_dopo) then ldc_dopo = 0
		ldc_q[ll_i] = min(min(ldc_residuo, ldc_dopo), ldc_da_dare)
		ldc_da_dare -= ldc_q[ll_i]
	next
	for ll_i = 1 to ll_n
		ldc_residuo = round(lds_part.getitemdecimal(ll_i, "residuo"), 2)
		if isnull(ldc_residuo) or ldc_residuo <= idc_chiusa then continue
		ldc_quota = min(ldc_residuo - ldc_q[ll_i], ldc_da_dare)
		ldc_q[ll_i] += ldc_quota
		ldc_da_dare -= ldc_quota
		ldc_lasciate += ldc_residuo - ldc_q[ll_i]
	next
	for ll_i = 1 to ll_n
		ldc_quota = ldc_q[ll_i]
		if ldc_quota < 0.1 then continue
		ldc_calo = lds_part.getitemdecimal(ll_i, "rdoc_calo")
		if isnull(ldc_calo) or ldc_calo <= 0 then continue
		ldc_peso = round(ldc_quota * 1000 / ldc_calo, 2)
		ldt_orig = lds_part.getitemdate(ll_i, "data_orig")
		ll_doc = of_documento(ll_conto, ll_guida, ll_reg, lds_part.getitemstring(ll_i, "doc_numero"), ldt_orig, ll_prog)
		if ll_doc <= 0 then
			destroy lds_part
			return -1
		end if
		ll_id_old = lds_part.getitemnumber(ll_i, "rdoc_id")
		ls_des = lds_part.getitemstring(ll_i, "descrizione")
		if isnull(ls_des) then ls_des = ""
		if of_riga(ll_doc, ll_prog + 1, ll_caus, lds_part.getitemnumber(ll_i, "rdoc_art_id"), lds_part.getitemnumber(ll_i, "tit_id"), &
				lds_part.getitemnumber(ll_i, "um_id"), ll_mag, ldc_peso, ldc_calo, ls_des, ll_id_old, ll_id_riga) <> 1 then
			destroy lds_part
			return -1
		end if
		ldc_resta -= ldc_peso * ldc_calo / 1000
		//scarichi gia' fatti da documenti del periodo nuovo: passano alla partita riaperta
		update dba.partita_scarico set id_apertura = :ll_id_riga
		where id_apertura = :ll_id_old
		and id_scarico in (select r.rdoc_id from dba.rdoc r, dba.doc d where r.rdoc_doc_id = d.doc_id and d.doc_data >= :id_ap);
		if sqlca.sqlcode < 0 then
			is_err = "Scarichi della partita di " + ls_chi + ": " + sqlca.sqlerrtext
			destroy lds_part
			return -1
		end if
		if sqlca.sqlnrows > 0 then il_scarichi += sqlca.sqlnrows
	next
	destroy lds_part
	if ldc_lasciate >= 1 then of_avviso(ls_chi + ": partite aperte per " + string(ldc_lasciate, "#,##0.00") + &
		" g in piu' del saldo, non riportate (le piu' vecchie).")
	if ldc_resta >= 1 then of_avviso(ls_chi + ": " + string(ldc_resta, "#,##0.00") + " g del saldo senza partita aperta, riga SALDO.")
end if
if ldc_resta < 0.1 then return 1

//--- 2) quello che resta: titolo piu' alto del metallo e articolo piu' usato con quel titolo
setnull(ll_tit)
select max(tit_titolo) into :ldc_titolo from dba.titolo where tit_met_id = :ll_met;
if isnull(ldc_titolo) or ldc_titolo <= 0 then
	is_err = "Il metallo di " + ls_chi + " non ha un titolo."
	return -1
end if
select min(tit_id) into :ll_tit from dba.titolo where tit_met_id = :ll_met and tit_titolo = :ldc_titolo;
if ib_partite and ls_cs = "C" and ldc_titolo <> 1000 then
	of_avviso(ls_chi + ": manca il titolo 1000, la riga SALDO si scarica solo con il titolo " + string(ldc_titolo) + ".")
end if
setnull(ll_art)
select top 1 rdoc_art_id, count(*) n into :ll_art, :ll_n
from dba.rdoc where tit_id = :ll_tit and rdoc_art_id is not null
group by rdoc_art_id order by n desc;
if sqlca.sqlcode <> 0 then setnull(ll_art)
ldc_peso = round(ldc_resta * 1000 / ldc_titolo, 2)
ll_doc = of_documento(ll_conto, ll_guida, ll_reg, "SALDO", id_a, ll_prog)
if ll_doc <= 0 then return -1
return of_riga(ll_doc, ll_prog + 1, ll_caus, ll_art, ll_tit, il_um_id, ll_mag, ldc_peso, ldc_titolo, &
	"Saldo al " + string(id_a, "dd/mm/yyyy"), ll_null, ll_id_riga)
end function

on n_riporto_saldi.create
call super::create
TriggerEvent( this, "constructor" )
end on

on n_riporto_saldi.destroy
TriggerEvent( this, "destructor" )
call super::destroy
end on

event destructor;if isvalid(ids_saldi) then destroy ids_saldi
if isvalid(ids_mappa) then destroy ids_mappa
end event

