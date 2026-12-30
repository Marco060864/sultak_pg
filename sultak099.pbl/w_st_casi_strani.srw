forward
global type w_st_casi_strani from w_stampa
end type
end forward

global type w_st_casi_strani from w_stampa
integer width = 4750
integer height = 2600
end type
global w_st_casi_strani w_st_casi_strani

on w_st_casi_strani.create
call super::create
end on

on w_st_casi_strani.destroy
call super::destroy
end on

event open;call super::open;//20261230 (richiesta utente) stampa delle righe con calo su metallo ancora da lavorare (ACLC, ACLF).
//Le righe arrivano gia' pronte da w_st_scheda_magazzino (wf_stampa_strani)
datastore lds_righe

lds_righe = message.powerobjectparm
if not isvalid(lds_righe) then return
dw_1.object.t_titolo.text = lds_righe.object.t_titolo.text
lds_righe.rowscopy(1, lds_righe.rowcount(), primary!, dw_1, 1, primary!)
dw_1.sort()
dw_1.groupcalc()
//metalli diversi: il totale generale non ha senso, restano i totali per metallo
if right(string(lds_righe.object.t_titolo.text), 1) = " " then dw_1.modify("DataWindow.Summary.Height=0")
end event

type pb_1 from w_stampa`pb_1 within w_st_casi_strani
end type

type cb_preview from w_stampa`cb_preview within w_st_casi_strani
end type

type dw_1 from w_stampa`dw_1 within w_st_casi_strani
string dataobject = "d_st_casi_strani"
end type

event dw_1::doubleclicked;call super::doubleclicked;//20261230 doppio click su una riga = apre il documento, come in w_st_scheda_magazzino
long ll_id_doc

if row > 0 then
	ll_id_doc = getitemnumber(row, "id_documento")
	if ll_id_doc > 0 then OpenWithParm(w_doc_ff, ll_id_doc)
end if
end event

type pb_salva_su_file from w_stampa`pb_salva_su_file within w_st_casi_strani
end type

type pb_stampa from w_stampa`pb_stampa within w_st_casi_strani
end type

type sle_pg from w_stampa`sle_pg within w_st_casi_strani
end type

type st_1 from w_stampa`st_1 within w_st_casi_strani
end type

type st_2 from w_stampa`st_2 within w_st_casi_strani
end type

type sle_copie from w_stampa`sle_copie within w_st_casi_strani
end type

type sle_zoom from w_stampa`sle_zoom within w_st_casi_strani
end type

type cb_7 from w_stampa`cb_7 within w_st_casi_strani
end type

type cb_6 from w_stampa`cb_6 within w_st_casi_strani
end type

type cb_pg_dopo from w_stampa`cb_pg_dopo within w_st_casi_strani
end type

type cb_pg_prima from w_stampa`cb_pg_prima within w_st_casi_strani
end type

type cb_esci from w_stampa`cb_esci within w_st_casi_strani
end type

