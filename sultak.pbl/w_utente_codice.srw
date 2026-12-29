forward
global type w_utente_codice from w_semplice_gd
end type
end forward

global type w_utente_codice from w_semplice_gd
integer width = 3067
end type
global w_utente_codice w_utente_codice

on w_utente_codice.create
call super::create
end on

on w_utente_codice.destroy
call super::destroy
end on

type cb_stampa from w_semplice_gd`cb_stampa within w_utente_codice
end type

type cb_ricerca from w_semplice_gd`cb_ricerca within w_utente_codice
integer y = 1124
end type

type cb_primo from w_semplice_gd`cb_primo within w_utente_codice
end type

type cb_ultimo from w_semplice_gd`cb_ultimo within w_utente_codice
end type

type cb_indietro from w_semplice_gd`cb_indietro within w_utente_codice
end type

type cb_avanti from w_semplice_gd`cb_avanti within w_utente_codice
end type

type dw_1 from w_semplice_gd`dw_1 within w_utente_codice
integer width = 2949
string dataobject = "d_lic_codice_utente"
end type

type cb_inserisci from w_semplice_gd`cb_inserisci within w_utente_codice
end type

type cb_salva from w_semplice_gd`cb_salva within w_utente_codice
end type

type cb_cancella from w_semplice_gd`cb_cancella within w_utente_codice
end type

type cb_annulla from w_semplice_gd`cb_annulla within w_utente_codice
end type

type cb_ok from w_semplice_gd`cb_ok within w_utente_codice
end type

