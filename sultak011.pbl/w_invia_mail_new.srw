forward
global type w_invia_mail_new from w_pop
end type
type cb_1 from commandbutton within w_invia_mail_new
end type
type dw_2 from udw_001 within w_invia_mail_new
end type
type cbx_logfile from checkbox within w_invia_mail_new
end type
type cbx_debugviewer from checkbox within w_invia_mail_new
end type
type lb_attachments from listbox within w_invia_mail_new
end type
type cbx_sendhtml from checkbox within w_invia_mail_new
end type
type cb_inserisci from commandbutton within w_invia_mail_new
end type
type cb_salva from commandbutton within w_invia_mail_new
end type
type cb_cancella from commandbutton within w_invia_mail_new
end type
type cb_allegati from commandbutton within w_invia_mail_new
end type
type cb_canc_allegati from commandbutton within w_invia_mail_new
end type
type dw_3 from udw_001 within w_invia_mail_new
end type
type rb_solo_mail from radiobutton within w_invia_mail_new
end type
type rb_solo_pec from radiobutton within w_invia_mail_new
end type
type rb_entrambe from radiobutton within w_invia_mail_new
end type
type cb_mailsend from commandbutton within w_invia_mail_new
end type
type cb_2 from commandbutton within w_invia_mail_new
end type
type pb_1 from picturebutton within w_invia_mail_new
end type
type pb_2 from picturebutton within w_invia_mail_new
end type
end forward

global type w_invia_mail_new from w_pop
integer width = 3291
integer height = 1828
boolean resizable = false
windowtype windowtype = response!
cb_1 cb_1
dw_2 dw_2
cbx_logfile cbx_logfile
cbx_debugviewer cbx_debugviewer
lb_attachments lb_attachments
cbx_sendhtml cbx_sendhtml
cb_inserisci cb_inserisci
cb_salva cb_salva
cb_cancella cb_cancella
cb_allegati cb_allegati
cb_canc_allegati cb_canc_allegati
dw_3 dw_3
rb_solo_mail rb_solo_mail
rb_solo_pec rb_solo_pec
rb_entrambe rb_entrambe
cb_mailsend cb_mailsend
cb_2 cb_2
pb_1 pb_1
pb_2 pb_2
end type
global w_invia_mail_new w_invia_mail_new

type prototypes

end prototypes

type variables
n_smtp gn_smtp
string is_tipo_ae
long il_id_doc
end variables

forward prototypes
public function string of_replace_all (string as_oldstring, string as_findstr, string as_replace)
public function string wf_rec_dati_server (string ls_dato_richiesto)
public function string of_getreg (string as_entry, string as_default)
public function boolean wf_mail_valida (string as_mail)
public function integer wf_dividi (string as_testo, string as_sep, ref string as_parti[])
public function string wf_invia_mailkit (string as_host, long al_porta, string as_sicurezza, string as_utente, string as_password, string as_mittente, string as_nome_mittente, string as_destinatari, string as_cc, string as_oggetto, string as_testo, string as_html, string as_allegati, string as_file_log)
public function string wf_xml_allegato ()
end prototypes

public function string of_replace_all (string as_oldstring, string as_findstr, string as_replace);String ls_newstring
Long ll_findstr, ll_replace, ll_pos

// get length of strings
ll_findstr = Len(as_findstr)
ll_replace = Len(as_replace)

// find first occurrence
ls_newstring = as_oldstring
ll_pos = Pos(ls_newstring, as_findstr)

Do While ll_pos > 0
	// replace old with new
	ls_newstring = Replace(ls_newstring, ll_pos, ll_findstr, as_replace)
	// find next occurrence
	ll_pos = Pos(ls_newstring, as_findstr, (ll_pos + ll_replace))
Loop

Return ls_newstring
end function

public function string wf_rec_dati_server (string ls_dato_richiesto);string ls_return
long ll_riga_corrente

ll_riga_corrente=dw_2.getrow()
ls_return=dw_2.getitemstring(ll_riga_corrente, ls_dato_richiesto)
return ls_return
end function

public function string of_getreg (string as_entry, string as_default);String ls_regkey, ls_regvalue

ls_regkey = "HKEY_CURRENT_USER\Software\TopWiz\EmailSMTP"

RegistryGet(ls_regkey, as_entry, ls_regvalue)
If ls_regvalue = "" Then
	ls_regvalue = as_default
End If

Return ls_regvalue

end function

public function boolean wf_mail_valida (string as_mail);//20261201 indirizzo valido: una sola @, testo prima, un punto dopo, niente spazi
long ll_at

if isnull(as_mail) then return false
as_mail = trim(as_mail)
if as_mail = "" or pos(as_mail, " ") > 0 then return false
ll_at = pos(as_mail, "@")
if ll_at <= 1 then return false
if pos(as_mail, "@", ll_at + 1) > 0 then return false
if pos(mid(as_mail, ll_at + 1), ".") <= 1 then return false
if right(as_mail, 1) = "." then return false
return true
end function

public function integer wf_dividi (string as_testo, string as_sep, ref string as_parti[]);//20261201 divide as_testo ai separatori as_sep (pezzi senza spazi ai lati), ritorna quanti sono
long ll_pos, ll_inizio
integer li_n

if isnull(as_testo) then return 0
ll_inizio = 1
ll_pos = pos(as_testo, as_sep, ll_inizio)
do while ll_pos > 0
	li_n++
	as_parti[li_n] = trim(mid(as_testo, ll_inizio, ll_pos - ll_inizio))
	ll_inizio = ll_pos + len(as_sep)
	ll_pos = pos(as_testo, as_sep, ll_inizio)
loop
li_n++
as_parti[li_n] = trim(mid(as_testo, ll_inizio))
return li_n
end function

public function string wf_invia_mailkit (string as_host, long al_porta, string as_sicurezza, string as_utente, string as_password, string as_mittente, string as_nome_mittente, string as_destinatari, string as_cc, string as_oggetto, string as_testo, string as_html, string as_allegati, string as_file_log);//20261201 invio con la DLL .NET SultakMail.dll (MailKit) nella cartella di Sultak (accanto a sultak.exe),
//caricata con DotNetAssembly di PowerBuilder: serve per la porta 465 (SSL implicito), che lo SMTPClient nativo non fa.
//Ritorna "OK" se la mail e' partita, altrimenti il motivo (mai la password). Sorgenti della DLL: C:\dati\claude\sultak_mail.
DotNetAssembly lnv_ass
DotNetObject lnv_mail
string ls_dll, ls_esito
long ll_rc

ls_dll = f_cartella_sultak() + "\SultakMail.dll"
if not FileExists(ls_dll) then return "manca " + ls_dll
lnv_ass = create DotNetAssembly
ll_rc = lnv_ass.LoadWithDotNetFramework(ls_dll)
if ll_rc <> 1 then
	ls_esito = "SultakMail.dll non caricata, codice " + string(ll_rc)
	if not isnull(lnv_ass.ErrorText) then ls_esito += ": " + lnv_ass.ErrorText
	destroy lnv_ass
	return ls_esito
end if
lnv_mail = create DotNetObject
ll_rc = lnv_ass.CreateInstance("SultakMail.Mailer", lnv_mail)
if ll_rc <> 1 then
	ls_esito = "SultakMail.Mailer non creato, codice " + string(ll_rc)
	if not isnull(lnv_ass.ErrorText) then ls_esito += ": " + lnv_ass.ErrorText
	destroy lnv_mail
	destroy lnv_ass
	return ls_esito
end if
if isnull(as_cc) then as_cc = ""
if isnull(as_html) then as_html = ""
if isnull(as_allegati) then as_allegati = ""
if isnull(as_file_log) then as_file_log = ""
ls_esito = lnv_mail.Invia(as_host, al_porta, as_sicurezza, as_utente, as_password, as_mittente, as_nome_mittente, as_destinatari, as_cc, as_oggetto, as_testo, as_html, as_allegati, as_file_log)
if isnull(ls_esito) or ls_esito = "" then ls_esito = "nessuna risposta da SultakMail.dll"
destroy lnv_mail
destroy lnv_ass
return ls_esito
end function

public function string wf_xml_allegato ();//20261215 file XML della fattura fra gli allegati: quello selezionato se e' .xml/.p7m,
//se no il primo .xml/.p7m della lista. Vuoto = nessuno.
integer i, li_sel
string ls_f

li_sel = lb_attachments.SelectedIndex()
if li_sel > 0 then
	ls_f = lb_attachments.Text(li_sel)
	if lower(right(ls_f, 4)) = ".xml" or lower(right(ls_f, 4)) = ".p7m" then return ls_f
end if
for i = 1 to lb_attachments.TotalItems()
	ls_f = lb_attachments.Text(i)
	if lower(right(ls_f, 4)) = ".xml" or lower(right(ls_f, 4)) = ".p7m" then return ls_f
next
return ""
end function

on w_invia_mail_new.create
int iCurrent
call super::create
this.cb_1=create cb_1
this.dw_2=create dw_2
this.cbx_logfile=create cbx_logfile
this.cbx_debugviewer=create cbx_debugviewer
this.lb_attachments=create lb_attachments
this.cbx_sendhtml=create cbx_sendhtml
this.cb_inserisci=create cb_inserisci
this.cb_salva=create cb_salva
this.cb_cancella=create cb_cancella
this.cb_allegati=create cb_allegati
this.cb_canc_allegati=create cb_canc_allegati
this.dw_3=create dw_3
this.rb_solo_mail=create rb_solo_mail
this.rb_solo_pec=create rb_solo_pec
this.rb_entrambe=create rb_entrambe
this.cb_mailsend=create cb_mailsend
this.cb_2=create cb_2
this.pb_1=create pb_1
this.pb_2=create pb_2
iCurrent=UpperBound(this.Control)
this.Control[iCurrent+1]=this.cb_1
this.Control[iCurrent+2]=this.dw_2
this.Control[iCurrent+3]=this.cbx_logfile
this.Control[iCurrent+4]=this.cbx_debugviewer
this.Control[iCurrent+5]=this.lb_attachments
this.Control[iCurrent+6]=this.cbx_sendhtml
this.Control[iCurrent+7]=this.cb_inserisci
this.Control[iCurrent+8]=this.cb_salva
this.Control[iCurrent+9]=this.cb_cancella
this.Control[iCurrent+10]=this.cb_allegati
this.Control[iCurrent+11]=this.cb_canc_allegati
this.Control[iCurrent+12]=this.dw_3
this.Control[iCurrent+13]=this.rb_solo_mail
this.Control[iCurrent+14]=this.rb_solo_pec
this.Control[iCurrent+15]=this.rb_entrambe
this.Control[iCurrent+16]=this.cb_mailsend
this.Control[iCurrent+17]=this.cb_2
this.Control[iCurrent+18]=this.pb_1
this.Control[iCurrent+19]=this.pb_2
end on

on w_invia_mail_new.destroy
call super::destroy
destroy(this.cb_1)
destroy(this.dw_2)
destroy(this.cbx_logfile)
destroy(this.cbx_debugviewer)
destroy(this.lb_attachments)
destroy(this.cbx_sendhtml)
destroy(this.cb_inserisci)
destroy(this.cb_salva)
destroy(this.cb_cancella)
destroy(this.cb_allegati)
destroy(this.cb_canc_allegati)
destroy(this.dw_3)
destroy(this.rb_solo_mail)
destroy(this.rb_solo_pec)
destroy(this.rb_entrambe)
destroy(this.cb_mailsend)
destroy(this.cb_2)
destroy(this.pb_1)
destroy(this.pb_2)
end on

event open;call super::open;s_e_mail ls_mail
integer i
long ll_riga


dw_1.insertrow(1)

dw_2.settransobject(sqlca)
dw_2.retrieve()

dw_3.settransobject(sqlca)

ls_mail=message.powerobjectparm
if isvalid(ls_mail) then
	for i= 1 to upperbound(ls_mail.s_allegato)
		lb_attachments.AddItem ( ls_mail.s_allegato[i])
	next
	is_tipo_ae=ls_mail.s_tipo_ae
	il_id_doc=ls_mail.l_id_doc
end if


if ls_mail.s_email_1> " " then
	dw_1.setitem(1, "destinatario", ls_mail.s_email_1)
end if
if isnull(ls_mail.s_testo) or ls_mail.s_testo=" " then ls_mail.s_testo= "  " 
dw_1.setitem(1, "testo", ls_mail.s_testo)

if  ls_mail.s_oggetto> " " then
	dw_1.setitem(1, "oggetto", ls_mail.s_oggetto)
end if
ll_riga=dw_2.find("codice= 'MAIL'", 1, 1000000)
dw_2.scrolltorow(ll_riga)
end event

type dw_1 from w_pop`dw_1 within w_invia_mail_new
integer x = 50
integer y = 52
integer width = 2007
integer height = 704
string dataobject = "d_posta_ex_new"
end type

type cb_1 from commandbutton within w_invia_mail_new
boolean visible = false
integer x = 2807
integer y = 1604
integer width = 411
integer height = 108
integer taborder = 20
boolean bringtotop = true
integer textsize = -10
integer weight = 400
fontcharset fontcharset = ansi!
fontpitch fontpitch = variable!
fontfamily fontfamily = swiss!
string facename = "Arial"
string text = "Invia"
end type

event clicked;String ls_body, ls_server, ls_uid, ls_pwd, ls_invia_mail, ls_campo_mail, ls_oggetto, ls_testo
String ls_filename, ls_port, ls_encrypt, ls_errormsg,ls_destinatario
Integer li_idx, li_max, i, li_pos, a, b, li_pos_2, li_destinatari_selezionati
Boolean lb_html, lb_Return
UInt lui_port
datetime ldt_data_ora_invio
string ls_send_email, ls_send_nome, ls_mittente, ls_nome_mittente, ls_allegati
long ll_riga_testa, ll_riga_mail, ll_id_invio
SetPointer(HourGlass!)

rb_solo_mail.checked=true

rb_solo_mail.triggerevent (clicked!)
dw_1.accepttext()
ls_mittente=wf_rec_dati_server("mittente")
if messagebox("Attenzione!", ls_mittente+ " invierà la mail e i suoi allegati agli indirizzi selezionati, va bene?", Stopsign!, yesno!)=1 then

	ls_server=wf_rec_dati_server("smtp")
	If ls_server = "" Then
		MessageBox("Edit Error", &
			"You must specify Server on the Settings tab first!", StopSign!)
		Return
	End If
	
	ls_oggetto=dw_1.getitemstring(1, "oggetto")
	If ls_oggetto= "" or isnull(ls_oggetto) Then
		MessageBox("Edit Error", &
		"Il campo Oggetto non può essere vuoto!", StopSign!)
		Return
	End If
	if left(is_tipo_ae, 2)<> "TD" then
		ls_testo=dw_1.getitemstring(1, "testo")
		If ls_testo = "" or isnull(ls_testo) Then
			MessageBox("Edit Error", "Il testo è richiesto!", StopSign!)
			Return
		End If
	
	end if
	ls_mittente=wf_rec_dati_server("mittente")
	//ls_indirizzo_mittente=wf_rec_dati_server("user_id")
	ls_nome_mittente=wf_rec_dati_server("nome_mittente")
	If Not gn_smtp.of_ValidEmail(ls_mittente, ls_errormsg) Then
		//sle_from_email.SetFocus()
		MessageBox("Edit Error", ls_errormsg, StopSign!)
		Return
	End If
	
	
	If cbx_sendhtml.Checked Then
		ls_body  = "<html><body bgcolor='#FFFFFF' topmargin=8 leftmargin=8><h2>"
		ls_body += of_replace_all(ls_testo, "~r~n", "<br>") + "</h2>"
		ls_body += "</body></html>"
		lb_html = True
	Else
		ls_body = ls_testo
		lb_html = False
	End If
	
	lui_port= long(wf_rec_dati_server("porta"))
	
	// *** set email properties *********************
	gn_smtp.of_ResetAll()
	gn_smtp.of_SetPort(lui_port)
	gn_smtp.of_SetServer(ls_server)
	gn_smtp.of_SetLogFile(cbx_logfile.Checked, "smtp_logfile8.txt")
	gn_smtp.of_SetDebugViewer(cbx_debugviewer.Checked)
	gn_smtp.of_SetSubject(ls_oggetto)
	gn_smtp.of_SetBody(ls_body, lb_html)
	gn_smtp.of_SetFrom(ls_mittente, ls_nome_mittente)
	
	//mando la copia a me stesso per verifica
	gn_smtp.of_AddAddress(ls_mittente, ls_nome_mittente)
	If Not gn_smtp.of_ValidEmail(ls_mittente, ls_errormsg) Then
		//sle_send_email.SetFocus()
		MessageBox("Edit Error", ls_errormsg, StopSign!)
		Return
	End If
	ls_destinatario=dw_1.getitemstring(1, "destinatario")
	if is_tipo_ae> "TD" then //è un fat elettronica il destinatario è da recuperare in azienda, HUB_ae
		select hub_ae
		into :ls_destinatario
		from dba.azienda
		;
		if isnull(ls_destinatario) or ls_destinatario<" " then
			messagebox("Attenzione!", "Non è specificato a quale HUB inviare la Fat-elettronica. Campo HUB_ae tabella AZIENDA! Invio interrotto!")
			return
		end if
	end if
	//aggiungo testa alla dw che memorizza i dati invio
	ll_riga_testa=dw_3.insertrow(0)
	dw_3.setitem(ll_riga_testa, "mittente", ls_mittente)
	dw_3.setitem(ll_riga_testa, "data_ora", today())
	//ls_condominio=dw_3.getitemstring(dw_3.getrow(), "condominio")

	dw_3.setitem(ll_riga_testa, "destinatario", ls_destinatario)
	dw_3.trigger event ue_update()
	ll_id_invio=dw_3.getitemnumber(ll_riga_testa, "id_invio")
	if ll_id_invio>0 then
			ls_send_email=""
			ls_send_nome=""
			ls_send_nome=ls_destinatario
			ls_send_email=ls_destinatario
			li_pos=pos(ls_mittente, ";")
			if li_pos>0 then //ci sono più indirizzi mail indicati nel campo mail: devo dividerli
				a=1
				do while li_pos>0
					ls_invia_mail=mid(ls_send_email, a, li_pos  - a)
					gn_smtp.of_AddAddress(ls_invia_mail, ls_send_nome)
					If Not gn_smtp.of_ValidEmail(ls_invia_mail, ls_errormsg) Then
						//sle_send_email.SetFocus()
						MessageBox("Edit Error", ls_errormsg, StopSign!)
						Return
					End If
					//memorizzo mail, nome, data_ora per il report ricevuta
					ll_riga_mail=dw_3.insertrow(0)
					dw_3.setitem(ll_riga_testa, "id_invio", ll_id_invio)
					dw_3.setitem(ll_riga_testa, "mittente", ls_invia_mail)
					dw_3.setitem(ll_riga_testa, "destinatario", ls_send_nome)
					//dw_3.setitem(ll_riga_testa,"avviso", ls_body)
					a=li_pos+1
					li_pos=pos(ls_send_email, ";", a)
					if li_pos<=0 then
						li_pos_2=pos(ls_send_email, "@", a)
						if li_pos_2>0 then  //c'è un altro indirizzo, recuperiamolo
							ls_invia_mail=mid(ls_send_email, a, len(ls_send_email) - a +1)
							gn_smtp.of_AddAddress(ls_invia_mail, ls_send_nome)
							If Not gn_smtp.of_ValidEmail(ls_invia_mail, ls_errormsg) Then
								//sle_send_email.SetFocus()
								MessageBox("Edit Error", ls_errormsg, StopSign!)
								Return
							End If
							ll_riga_mail=dw_3.insertrow(0)
							dw_3.setitem(ll_riga_testa, "id_invio", ll_id_invio)
							dw_3.setitem(ll_riga_testa, "mittente", ls_invia_mail)
							dw_3.setitem(ll_riga_testa, "destinatario", ls_send_nome)
							//dw_3.setitem(ll_riga_testa,"avviso", ls_body)
						end if
					end if
				loop
				
			else
				//gn_smtp.of_AddAddress(sle_send_email.text, sle_send_name.text)
				gn_smtp.of_AddAddress(ls_send_email, ls_send_nome)
				If Not gn_smtp.of_ValidEmail(ls_send_email, ls_errormsg) Then
					//sle_send_email.SetFocus()
					MessageBox("Edit Error", ls_errormsg, StopSign!)
					Return
				End If
				//ll_riga_mail=dw_3.insertrow(0)
				dw_3.setitem(ll_riga_testa, "id_invio", ll_id_invio)
				dw_3.setitem(ll_riga_testa, "mittente", ls_send_email)
				dw_3.setitem(ll_riga_testa, "destinatario", ls_send_nome)
				//dw_3.setitem(ll_riga_testa,"avviso", ls_body)
			end if
			
	
		if dw_3.trigger event ue_update()<>1 then
			MessageBox("Attenzione!", "Errore nel salvataggio del report 'RICEVUTA LISTA'. Contattare l'assistenza!")
		end if

	dw_1.setfilter("")
	dw_1.filter()
	//fine 2016-05-11
	
	// *** set Userid/Password if required **********
	//If of_getreg("Auth", "N") = "Y" Then
	if wf_rec_dati_server("auth")= "Y" then
		ls_uid = wf_rec_dati_server("user_id")//of_getreg("Userid", "")
		ls_pwd =wf_rec_dati_server("password")// of_getreg("Password", "")
		gn_smtp.of_SetLogin(ls_uid, ls_pwd)
	End If
	
	// *** add any attachments **********************
	li_max = lb_attachments.TotalItems()
	For li_idx = 1 To li_max
		ls_filename = lb_attachments.Text(li_idx)
		gn_smtp.of_AddAttachment(ls_filename)
		ls_allegati+=ls_filename+";"
	Next
	dw_3.setitem(ll_riga_testa,"allegati", ls_allegati)
	// *** send the message *************************
	ls_encrypt = of_getreg("Encrypt", "None")
	ls_encrypt=wf_rec_dati_server("ssl")
	//guardo se la fat è già stata inviata
	if is_tipo_ae> "TD" then
		select data_ora_invio
		into :ldt_data_ora_invio
		from dba.FE_invio
		where doc_id=:il_id_doc
		;
		if string(ldt_data_ora_invio, "yyyy-mm-dd hh:mm")> string(datetime("2018-12-01"),"yyyy-mm-dd hh:mm")   then
			if messagebox("Attenzione!", "Il documento è stato già inviato una volta ("+ string(ldt_data_ora_invio, "yyyy-mm-dd hh:mm")+"). Vuoi inviarlo ancora lo stesso?", stopsign!, yesno!)=2 then
				return
			end if
		end if
	end if
	//fien controllo
	choose case ls_encrypt
		case "SSL"
			lb_Return = gn_smtp.of_SendSSLMail()
		case "TLS"
			lb_Return = gn_smtp.of_SendTLSMail()
		case else
			lb_Return = gn_smtp.of_SendMail()
	end choose
	
	If lb_Return Then
		MessageBox("SendMail", "Mail successfully sent!")
		dw_3.setitem(ll_riga_testa, "invio_ok", "S")
		//memorizzo oggetto e testo per riproporli la prossima volta
		//SetProfileString ( "ermes.ini", "Ultima_Mail", "Oggetto", ls_oggetto)
		//SetProfileString ( "ermes.ini", "Ultima_Mail", "Testo", ls_testo )
		//SE è una Fat. elettronica aggiorno il cntatore e salvo i dati nella FE_invio
		if is_tipo_ae> "TD" then
			f_salva_invio(il_id_doc)
			post close(parent)
		END IF
	Else
		MessageBox("SendMail Error", gn_smtp.of_GetLastError())
		dw_3.setitem(ll_riga_testa, "invio_ok", "N")
	End If
	if dw_3.trigger event ue_update()<>1 then
		MessageBox("Attenzione!", "Errore nel salvataggio ESITO INVIO. Contattare l'assistenza!")
	end if
	end if
else
	MessageBox("Attenzione!", "Errore nel salvataggio del report 'RICEVUTA'. Contattare l'assistenza!")
end if

end event

type dw_2 from udw_001 within w_invia_mail_new
integer x = 50
integer y = 1268
integer width = 3159
integer height = 276
integer taborder = 30
boolean bringtotop = true
string dataobject = "d_dati_mail"
end type

type cbx_logfile from checkbox within w_invia_mail_new
integer x = 2094
integer y = 900
integer width = 270
integer height = 76
boolean bringtotop = true
integer textsize = -8
integer weight = 400
fontcharset fontcharset = ansi!
fontpitch fontpitch = variable!
fontfamily fontfamily = swiss!
string facename = "Arial"
long textcolor = 33554432
long backcolor = 67108864
string text = "Log File"
boolean checked = true
end type

type cbx_debugviewer from checkbox within w_invia_mail_new
integer x = 2400
integer y = 900
integer width = 247
integer height = 76
boolean bringtotop = true
integer textsize = -8
integer weight = 400
fontcharset fontcharset = ansi!
fontpitch fontpitch = variable!
fontfamily fontfamily = swiss!
string facename = "Arial"
long textcolor = 33554432
long backcolor = 67108864
string text = "Debug"
end type

type lb_attachments from listbox within w_invia_mail_new
integer x = 2094
integer y = 52
integer width = 1138
integer height = 704
integer taborder = 30
boolean bringtotop = true
integer textsize = -10
integer weight = 400
fontcharset fontcharset = ansi!
fontpitch fontpitch = variable!
fontfamily fontfamily = swiss!
string facename = "Arial"
long textcolor = 33554432
boolean hscrollbar = true
boolean vscrollbar = true
borderstyle borderstyle = stylelowered!
end type

type cbx_sendhtml from checkbox within w_invia_mail_new
integer x = 2683
integer y = 900
integer width = 242
integer height = 76
boolean bringtotop = true
integer textsize = -8
integer weight = 400
fontcharset fontcharset = ansi!
fontpitch fontpitch = variable!
fontfamily fontfamily = swiss!
string facename = "Arial"
long textcolor = 33554432
long backcolor = 67108864
string text = "HTLM"
boolean checked = true
end type

type cb_inserisci from commandbutton within w_invia_mail_new
integer x = 55
integer y = 1592
integer width = 411
integer height = 108
integer taborder = 40
boolean bringtotop = true
integer textsize = -10
integer weight = 400
fontcharset fontcharset = ansi!
fontpitch fontpitch = variable!
fontfamily fontfamily = swiss!
string facename = "Arial"
string text = "Inserisci"
end type

event clicked;long ll_riga
ll_riga=dw_2.trigger event ue_insert(0)
end event

type cb_salva from commandbutton within w_invia_mail_new
integer x = 539
integer y = 1592
integer width = 411
integer height = 108
integer taborder = 50
boolean bringtotop = true
integer textsize = -10
integer weight = 400
fontcharset fontcharset = ansi!
fontpitch fontpitch = variable!
fontfamily fontfamily = swiss!
string facename = "Arial"
string text = "Salva"
end type

event clicked;dw_2.accepttext()
dw_2.trigger event ue_update()
end event

type cb_cancella from commandbutton within w_invia_mail_new
integer x = 983
integer y = 1592
integer width = 411
integer height = 108
integer taborder = 60
boolean bringtotop = true
integer textsize = -10
integer weight = 400
fontcharset fontcharset = ansi!
fontpitch fontpitch = variable!
fontfamily fontfamily = swiss!
string facename = "Arial"
string text = "Cancella"
end type

event clicked;long ll_riga_da_cancellare
ll_riga_da_cancellare=dw_2.getrow()
dw_2.trigger event ue_delete(ll_riga_da_cancellare)	
end event

type cb_allegati from commandbutton within w_invia_mail_new
integer x = 2103
integer y = 768
integer width = 370
integer height = 92
integer taborder = 40
boolean bringtotop = true
integer textsize = -10
integer weight = 400
fontcharset fontcharset = ansi!
fontpitch fontpitch = variable!
fontfamily fontfamily = swiss!
string facename = "Arial"
string text = "Aggiungi"
end type

event clicked;String ls_pathname, ls_filename, ls_filter
Integer li_rc

ls_filter = "All files,*.*"

li_rc = GetFileOpenName("Select File to Attach", &
		ls_pathname, ls_filename, "", ls_filter)

If li_rc = 1 Then
	lb_attachments.AddItem(ls_pathname)
End If
end event

type cb_canc_allegati from commandbutton within w_invia_mail_new
integer x = 2853
integer y = 772
integer width = 370
integer height = 92
integer taborder = 50
boolean bringtotop = true
integer textsize = -10
integer weight = 400
fontcharset fontcharset = ansi!
fontpitch fontpitch = variable!
fontfamily fontfamily = swiss!
string facename = "Arial"
string text = "Cancella"
end type

event clicked;// delete attachment

Integer li_row

li_row = lb_attachments.SelectedIndex()
If li_row > 0 Then
	lb_attachments.DeleteItem(li_row)
End If
end event

type dw_3 from udw_001 within w_invia_mail_new
integer x = 50
integer y = 772
integer width = 2021
integer height = 484
integer taborder = 40
boolean bringtotop = true
string dataobject = "d_invio"
end type

type rb_solo_mail from radiobutton within w_invia_mail_new
integer x = 2094
integer y = 1036
integer width = 411
integer height = 76
boolean bringtotop = true
integer textsize = -8
integer weight = 400
fontcharset fontcharset = ansi!
fontpitch fontpitch = variable!
fontfamily fontfamily = swiss!
string facename = "Arial"
long textcolor = 33554432
long backcolor = 67108864
string text = "Mail"
boolean checked = true
end type

event clicked;long ll_riga

if checked=true then
	ll_riga=dw_2.find("codice= 'MAIL'", 1, 1000000)
	dw_2.scrolltorow(ll_riga)
end if
end event

type rb_solo_pec from radiobutton within w_invia_mail_new
integer x = 2395
integer y = 1036
integer width = 411
integer height = 76
boolean bringtotop = true
integer textsize = -8
integer weight = 400
fontcharset fontcharset = ansi!
fontpitch fontpitch = variable!
fontfamily fontfamily = swiss!
string facename = "Arial"
long textcolor = 33554432
long backcolor = 67108864
string text = "Pec"
end type

event clicked;long ll_riga

if checked=true then
	ll_riga=dw_2.find("codice= 'PEC'", 1, 1000000)
	dw_2.scrolltorow(ll_riga)
end if
end event

type rb_entrambe from radiobutton within w_invia_mail_new
integer x = 2683
integer y = 1032
integer width = 343
integer height = 76
boolean bringtotop = true
integer textsize = -8
integer weight = 400
fontcharset fontcharset = ansi!
fontpitch fontpitch = variable!
fontfamily fontfamily = swiss!
string facename = "Arial"
long textcolor = 33554432
long backcolor = 67108864
string text = "Entrambe"
end type

type cb_mailsend from commandbutton within w_invia_mail_new
boolean visible = false
integer x = 2304
integer y = 1604
integer width = 411
integer height = 108
integer taborder = 30
boolean bringtotop = true
integer textsize = -10
integer weight = 400
fontcharset fontcharset = ansi!
fontpitch fontpitch = variable!
fontfamily fontfamily = swiss!
string facename = "Arial"
string text = "Invia PEC"
end type

event clicked;String ls_body, ls_server, ls_uid, ls_pwd, ls_invia_mail, ls_campo_mail, ls_oggetto, ls_testo, ls_string_invio, ls_auth, ls_from_to, ls_allegati2
String ls_filename, ls_port, ls_encrypt, ls_errormsg,ls_destinatario
Integer li_idx, li_max, i, li_pos, a, b, li_pos_2, li_destinatari_selezionati
Boolean lb_html, lb_Return
UInt lui_port
datetime ldt_data_ora_invio
string ls_send_email, ls_send_nome, ls_mittente, ls_nome_mittente, ls_allegati
long ll_riga_testa, ll_riga_mail, ll_id_invio
SetPointer(HourGlass!)


rb_solo_pec.checked=true
rb_solo_pec.triggerevent (clicked!)
dw_1.accepttext()
ls_mittente=wf_rec_dati_server("mittente")
if messagebox("Attenzione!", ls_mittente+ " invierà la mail e i suoi allegati agli indirizzi selezionati, va bene?", Stopsign!, yesno!)=1 then

	ls_server=wf_rec_dati_server("smtp")
	If ls_server = "" Then
		MessageBox("Edit Error", &
			"You must specify Server on the Settings tab first!", StopSign!)
		Return
	End If
	
	ls_oggetto=dw_1.getitemstring(1, "oggetto")
	If ls_oggetto= "" or isnull(ls_oggetto) Then
		MessageBox("Edit Error", &
		"Il campo Oggetto non può essere vuoto!", StopSign!)
		Return
	End If
	if left(is_tipo_ae, 2)<> "TD" then
		ls_testo=dw_1.getitemstring(1, "testo")
		If ls_testo = "" or isnull(ls_testo) Then
			MessageBox("Edit Error", "Il testo è richiesto!", StopSign!)
			Return
		End If
	
	end if
//	ls_mittente=wf_rec_dati_server("mittente")
	//ls_indirizzo_mittente=wf_rec_dati_server("user_id")
	ls_nome_mittente=wf_rec_dati_server("nome_mittente")
	If Not gn_smtp.of_ValidEmail(ls_mittente, ls_errormsg) Then  //ls mittente è l'indirizzo mail
		//sle_from_email.SetFocus()
		MessageBox("Edit Error", ls_errormsg, StopSign!)
		Return
	End If
	
	
	If cbx_sendhtml.Checked Then
		ls_body  = "<html><body bgcolor='#FFFFFF' topmargin=8 leftmargin=8><h2>"
		ls_body += of_replace_all(ls_testo, "~r~n", "<br>") + "</h2>"
		ls_body += "</body></html>"
		lb_html = True
	Else
		ls_body = ls_testo
		lb_html = False
	End If
	
	lui_port= long(wf_rec_dati_server("porta"))
	
	// *** set email properties *********************
//	gn_smtp.of_ResetAll()
//	gn_smtp.of_SetPort(lui_port)
//	gn_smtp.of_SetServer(ls_server)
//	gn_smtp.of_SetLogFile(cbx_logfile.Checked, "smtp_logfile8.txt")
//	gn_smtp.of_SetDebugViewer(cbx_debugviewer.Checked)
//	gn_smtp.of_SetSubject(ls_oggetto)
//	gn_smtp.of_SetBody(ls_body, lb_html)
//	gn_smtp.of_SetFrom(ls_mittente, ls_nome_mittente)
	
	//mando la copia a me stesso per verifica
	//gn_smtp.of_AddAddress(ls_mittente, ls_nome_mittente)
//	If Not gn_smtp.of_ValidEmail(ls_mittente, ls_errormsg) Then
//		//sle_send_email.SetFocus()
//		MessageBox("Edit Error", ls_errormsg, StopSign!)
//		Return
//	End If
	ls_destinatario=dw_1.getitemstring(1, "destinatario")
	if is_tipo_ae> "TD" then //è un fat elettronica il destinatario è da recuperare in azienda, HUB_ae
		select hub_ae
		into :ls_destinatario
		from dba.azienda
		;
		if isnull(ls_destinatario) or ls_destinatario<" " then
			messagebox("Attenzione!", "Non è specificato a quale HUB inviare la Fat-elettronica. Campo HUB_ae tabella AZIENDA! Invio interrotto!")
			return
		end if
	end if
	//aggiungo testa alla dw che memorizza i dati invio
	ll_riga_testa=dw_3.insertrow(0)
	dw_3.setitem(ll_riga_testa, "mittente", ls_mittente)
	dw_3.setitem(ll_riga_testa, "data_ora", today())
	//ls_condominio=dw_3.getitemstring(dw_3.getrow(), "condominio")

	dw_3.setitem(ll_riga_testa, "destinatario", ls_destinatario)
	dw_3.trigger event ue_update()
	ll_id_invio=dw_3.getitemnumber(ll_riga_testa, "id_invio")
	if ll_id_invio>0 then
			ls_send_email=""
			ls_send_nome=""
			ls_send_nome=ls_destinatario
			ls_send_email=ls_destinatario
			li_pos=pos(ls_mittente, ";")
			if li_pos>0 then //ci sono più indirizzi mail indicati nel campo mail: devo dividerli
				a=1
				do while li_pos>0
					ls_invia_mail=mid(ls_send_email, a, li_pos  - a)
					gn_smtp.of_AddAddress(ls_invia_mail, ls_send_nome)
					If Not gn_smtp.of_ValidEmail(ls_invia_mail, ls_errormsg) Then
						//sle_send_email.SetFocus()
						MessageBox("Edit Error", ls_errormsg, StopSign!)
						Return
					End If
					//memorizzo mail, nome, data_ora per il report ricevuta
					ll_riga_mail=dw_3.insertrow(0)
					dw_3.setitem(ll_riga_testa, "id_invio", ll_id_invio)
					dw_3.setitem(ll_riga_testa, "mittente", ls_invia_mail)
					dw_3.setitem(ll_riga_testa, "destinatario", ls_send_nome)
					//dw_3.setitem(ll_riga_testa,"avviso", ls_body)
					a=li_pos+1
					li_pos=pos(ls_send_email, ";", a)
					if li_pos<=0 then
						li_pos_2=pos(ls_send_email, "@", a)
						if li_pos_2>0 then  //c'è un altro indirizzo, recuperiamolo
							ls_invia_mail=mid(ls_send_email, a, len(ls_send_email) - a +1)
							gn_smtp.of_AddAddress(ls_invia_mail, ls_send_nome)
							If Not gn_smtp.of_ValidEmail(ls_invia_mail, ls_errormsg) Then
								//sle_send_email.SetFocus()
								MessageBox("Edit Error", ls_errormsg, StopSign!)
								Return
							End If
							ll_riga_mail=dw_3.insertrow(0)
							dw_3.setitem(ll_riga_testa, "id_invio", ll_id_invio)
							dw_3.setitem(ll_riga_testa, "mittente", ls_invia_mail)
							dw_3.setitem(ll_riga_testa, "destinatario", ls_send_nome)
							//dw_3.setitem(ll_riga_testa,"avviso", ls_body)
						end if
					end if
				loop
				
			else
				//gn_smtp.of_AddAddress(sle_send_email.text, sle_send_name.text)
				gn_smtp.of_AddAddress(ls_send_email, ls_send_nome)
				If Not gn_smtp.of_ValidEmail(ls_send_email, ls_errormsg) Then
					//sle_send_email.SetFocus()
					MessageBox("Edit Error", ls_errormsg, StopSign!)
					Return
				End If
				//ll_riga_mail=dw_3.insertrow(0)
				dw_3.setitem(ll_riga_testa, "id_invio", ll_id_invio)
				dw_3.setitem(ll_riga_testa, "mittente", ls_send_email)
				dw_3.setitem(ll_riga_testa, "destinatario", ls_send_nome)
				//dw_3.setitem(ll_riga_testa,"avviso", ls_body)
			end if
			
	
		if dw_3.trigger event ue_update()<>1 then
			MessageBox("Attenzione!", "Errore nel salvataggio del report 'RICEVUTA LISTA'. Contattare l'assistenza!")
		end if

	dw_1.setfilter("")
	dw_1.filter()
	//fine 2016-05-11
	
	// *** set Userid/Password if required **********
	//If of_getreg("Auth", "N") = "Y" Then
	if wf_rec_dati_server("auth")= "Y" then
		ls_uid = wf_rec_dati_server("user_id")//of_getreg("Userid", "")
		ls_pwd =wf_rec_dati_server("password")// of_getreg("Password", "")
		gn_smtp.of_SetLogin(ls_uid, ls_pwd)
	End If
	
	// *** add any attachments **********************
	li_max = lb_attachments.TotalItems()
	For li_idx = 1 To li_max
		ls_filename = lb_attachments.Text(li_idx)
		gn_smtp.of_AddAttachment(ls_filename)
		ls_allegati2+=" -attach "+ls_filename
		ls_allegati+='"'+ls_filename+";"
	Next
	ls_allegati+='"'
	dw_3.setitem(ll_riga_testa,"allegati", ls_allegati)
	// *** send the message *************************
	ls_encrypt = of_getreg("Encrypt", "None")
	ls_encrypt=wf_rec_dati_server("ssl")
	//guardo se la fat è già stata inviata
	if is_tipo_ae> "TD" then
		select data_ora_invio
		into :ldt_data_ora_invio
		from dba.FE_invio
		where doc_id=:il_id_doc
		;
		if string(ldt_data_ora_invio, "yyyy-mm-dd hh:mm")> string(datetime("2018-12-01"),"yyyy-mm-dd hh:mm")   then
			if messagebox("Attenzione!", "Il documento è stato già inviato una volta ("+ string(ldt_data_ora_invio, "yyyy-mm-dd hh:mm")+"). Vuoi inviarlo ancora lo stesso?", stopsign!, yesno!)=2 then
				return
			end if
		end if
	end if
	//fien controllo
	choose case ls_encrypt
		case "SSL"
			ls_auth= " -ssl "
			//lb_Return = gn_smtp.of_SendSSLMail()
		case "TLS"
			ls_auth= " -starttsl "
			//lb_Return = gn_smtp.of_SendTLSMail()
		case else
			//lb_Return = gn_smtp.of_SendMail()
	end choose
	ls_auth+= " -port "+string(lui_port)
	ls_auth+=  " -smtp "+ls_server
	if wf_rec_dati_server("auth")= "Y" then ls_auth+=  " -auth "
	ls_auth+= " -user "+ls_uid+' -pass "'+ls_pwd+'"'
	ls_from_to=" -f "+ls_mittente+" -t "+ls_destinatario
	
	ls_allegati2=lower(ls_allegati2)  //valutare se tenerlo o meno ...
	//ls_string_invio="mailsend.exe -v "+ls_auth+ " -sub "+ls_oggetto +ls_from_to+ls_allegati2
	ls_string_invio="mailsend.exe -v "+ls_auth+ " -sub "+ls_oggetto +ls_from_to+ls_allegati2
					
	run (ls_string_invio)
	
//	If lb_Return Then
//		MessageBox("SendMail", "Mail successfully sent!")
//		dw_3.setitem(ll_riga_testa, "invio_ok", "S")
//		//memorizzo oggetto e testo per riproporli la prossima volta
//		//SetProfileString ( "ermes.ini", "Ultima_Mail", "Oggetto", ls_oggetto)
//		//SetProfileString ( "ermes.ini", "Ultima_Mail", "Testo", ls_testo )
//		//SE è una Fat. elettronica aggiorno il cntatore e salvo i dati nella FE_invio
//		if is_tipo_ae> "TD" then
//			f_salva_invio(il_id_doc)
//			post close(parent)
//		END IF
//	Else
//		MessageBox("SendMail Error", gn_smtp.of_GetLastError())
//		dw_3.setitem(ll_riga_testa, "invio_ok", "N")
//	End If
//	if dw_3.trigger event ue_update()<>1 then
//		MessageBox("Attenzione!", "Errore nel salvataggio ESITO INVIO. Contattare l'assistenza!")
//	end if
	end if
else
	MessageBox("Attenzione!", "Errore nel salvataggio del report 'RICEVUTA'. Contattare l'assistenza!")
end if
//
end event

type cb_2 from commandbutton within w_invia_mail_new
integer x = 2094
integer y = 1140
integer width = 1115
integer height = 112
integer taborder = 60
boolean bringtotop = true
integer textsize = -10
integer weight = 400
fontcharset fontcharset = ansi!
fontpitch fontpitch = variable!
fontfamily fontfamily = swiss!
string facename = "Arial"
string text = "INVIA MAIL"
end type

event clicked;//20261201 INVIA MAIL con le funzioni di PowerBuilder 2025, non piu mailsend.exe.
//- porta 465 (SSL implicito, es. smtp.libero.it): DLL .NET SultakMail.dll (MailKit) accanto a sultak.exe,
//  caricata con DotNetAssembly: lo SMTPClient nativo di PB fa solo STARTTLS ("SSL is not supported");
//- altre porte (587, 25): SMTPClient nativo, come Nitatron uo_mail.of_new_mailsender;
//  20261203 se fallisce si riprova con la DLL MailKit (ripiego).
//Configurazione dalla riga di dati_mail selezionata (MAIL o PEC): smtp, porta, ssl, auth, user_id, password, mittente,
//nome_mittente. Fattura elettronica (tipo_ae TD..): destinatario = azienda.hub_ae, controllo "gia inviata" su FE_invio,
//f_salva_invio solo se l invio riesce. Registro invii in dw_3 (d_invio). Niente copie nascoste (la PEC non le accetta).
string ls_mittente, ls_nome_mittente, ls_server, ls_oggetto, ls_testo, ls_html, ls_destinatario, ls_errore
string ls_ssl, ls_auth, ls_uid, ls_pwd, ls_cod_riga, ls_indirizzi[], ls_vuoto[], ls_allegati, ls_file, ls_log, ls_esito
string ls_dest_validi, ls_esito_net, ls_file_log
string ls_esito_dll, ls_file_log_dll, ls_via   //20261203 ripiego MailKit
integer li_rc, li_n, i
long ll_riga_dati, ll_riga_testa, ll_dest_ok, ll_dest_scartati, ll_porta
datetime ldt_data_ora_invio
SMTPClient lnv_smtp

//20261224 licenza non valida: sola consultazione
if f_sola_consultazione(true) then return
SetPointer(HourGlass!)
if isnull(is_tipo_ae) then is_tipo_ae = ""
dw_1.accepttext()
ll_riga_dati = dw_2.getrow()
if ll_riga_dati <= 0 then
	messagebox("Attenzione!", "Scegliere la configurazione di invio (Mail o Pec).")
	return
end if
ls_cod_riga = upper(trim(wf_rec_dati_server("codice")))
ls_mittente = trim(wf_rec_dati_server("mittente"))
ls_nome_mittente = trim(wf_rec_dati_server("nome_mittente"))
ls_server = trim(wf_rec_dati_server("smtp"))
if isnull(ls_mittente) then ls_mittente = ""
if isnull(ls_nome_mittente) or ls_nome_mittente = "" then ls_nome_mittente = ls_mittente
if isnull(ls_server) or ls_server = "" then
	messagebox("Attenzione!", "Manca il server SMTP nella configurazione " + ls_cod_riga + ".", StopSign!)
	return
end if
if not wf_mail_valida(ls_mittente) then
	messagebox("Attenzione!", "Mittente non valido nella configurazione " + ls_cod_riga + ": '" + ls_mittente + "'.", StopSign!)
	return
end if
ll_porta = long(trim(wf_rec_dati_server("porta")))
if isnull(ll_porta) or ll_porta <= 0 then ll_porta = 587

ls_oggetto = dw_1.getitemstring(1, "oggetto")
if isnull(ls_oggetto) or trim(ls_oggetto) = "" then
	messagebox("Attenzione!", "Il campo Oggetto non puo' essere vuoto!", StopSign!)
	return
end if
ls_testo = dw_1.getitemstring(1, "testo")
if isnull(ls_testo) then ls_testo = ""
if left(is_tipo_ae, 2) <> "TD" and trim(ls_testo) = "" then
	messagebox("Attenzione!", "Il testo e' richiesto!", StopSign!)
	return
end if
ls_html = ""
if cbx_sendhtml.Checked then
	ls_html = "<html><body bgcolor='#FFFFFF' topmargin=8 leftmargin=8><h2>"
	ls_html += of_replace_all(ls_testo, "~r~n", "<br>") + "</h2></body></html>"
end if

//destinatari: fattura elettronica -> HUB/SdI dell azienda, se no il campo destinatario (piu indirizzi separati da ; o ,)
ls_destinatario = dw_1.getitemstring(1, "destinatario")
if left(is_tipo_ae, 2) = "TD" then
	select hub_ae into :ls_destinatario from dba.azienda;
	if isnull(ls_destinatario) or trim(ls_destinatario) = "" then
		messagebox("Attenzione!", "Non e' specificato a quale HUB inviare la fattura elettronica (campo hub_ae della tabella AZIENDA). Invio interrotto!")
		return
	end if
end if
if isnull(ls_destinatario) then ls_destinatario = ""
ls_destinatario = trim(of_replace_all(ls_destinatario, ",", ";"))
ls_indirizzi = ls_vuoto
li_n = wf_dividi(ls_destinatario, ";", ls_indirizzi)
for i = 1 to li_n
	if ls_indirizzi[i] = "" then continue
	if wf_mail_valida(ls_indirizzi[i]) then
		if ls_dest_validi <> "" then ls_dest_validi += ";"
		ls_dest_validi += ls_indirizzi[i]
		ll_dest_ok++
	else
		messagebox("Attenzione!", "Indirizzo non valido, scartato: '" + ls_indirizzi[i] + "'")
		ll_dest_scartati++
	end if
next
if ll_dest_ok = 0 then
	messagebox("Attenzione!", "La mail NON e' stata inviata: nessun destinatario valido.")
	return
end if

//allegati: tutti devono esistere
for i = 1 to lb_attachments.TotalItems()
	ls_file = trim(lb_attachments.Text(i))
	if ls_file = "" then continue
	if not FileExists(ls_file) then
		messagebox("Attenzione!", "La mail NON e' stata inviata: l allegato non esiste~r~n" + ls_file)
		return
	end if
	if ls_allegati <> "" then ls_allegati += ";"
	ls_allegati += ls_file
next

if messagebox("Attenzione!", ls_mittente + " (" + ls_cod_riga + ") inviera' la mail e i suoi allegati a: " + ls_dest_validi + ". Va bene?", StopSign!, YesNo!) <> 1 then return

//fattura gia inviata?
if left(is_tipo_ae, 2) = "TD" then
	setnull(ldt_data_ora_invio)
	select max(data_ora_invio) into :ldt_data_ora_invio from dba.FE_invio where doc_id = :il_id_doc;
	if not isnull(ldt_data_ora_invio) then
		if messagebox("Attenzione!", "Il documento e' gia' stato inviato una volta (" + string(ldt_data_ora_invio, "dd/mm/yyyy hh:mm") + "). Inviarlo ancora lo stesso?", StopSign!, YesNo!, 2) = 2 then return
	end if
end if

//credenziali: auth N = senza autenticazione, altrimenti utente (o il mittente) e password
ls_auth = upper(trim(wf_rec_dati_server("auth")))
if isnull(ls_auth) then ls_auth = ""
ls_uid = ""
ls_pwd = ""
if ls_auth <> "N" then
	ls_uid = wf_rec_dati_server("user_id")
	ls_pwd = wf_rec_dati_server("password")
	if isnull(ls_uid) or trim(ls_uid) = "" then ls_uid = ls_mittente
	if isnull(ls_pwd) then ls_pwd = ""
	ls_uid = trim(ls_uid)
end if
ls_ssl = upper(trim(wf_rec_dati_server("ssl")))
if isnull(ls_ssl) then ls_ssl = ""

//log (MailKit nasconde le credenziali; lo SMTPClient no: solo se richiesto)
ls_file_log = ""
if cbx_logfile.Checked then
	ls_log = f_cartella_sultak() + "\log"
	if not DirectoryExists(ls_log) then CreateDirectory(ls_log)
	ls_file_log = ls_log + "\smtp_log.txt"
end if

//registro invii (report RICEVUTA)
ll_riga_testa = dw_3.insertrow(0)
dw_3.setitem(ll_riga_testa, "mittente", left(ls_mittente, 80))
dw_3.setitem(ll_riga_testa, "destinatario", left(ls_dest_validi, 80))
dw_3.setitem(ll_riga_testa, "data_ora", datetime(today(), now()))
dw_3.setitem(ll_riga_testa, "allegati", ls_allegati)

if ll_porta = 465 then
	//SSL implicito: DLL MailKit
	if ls_ssl = "NONE" then
		ls_esito_net = wf_invia_mailkit(ls_server, ll_porta, "NONE", ls_uid, ls_pwd, ls_mittente, ls_nome_mittente, ls_dest_validi, "", ls_oggetto, ls_testo, ls_html, ls_allegati, ls_file_log)
	else
		ls_esito_net = wf_invia_mailkit(ls_server, ll_porta, "SSL", ls_uid, ls_pwd, ls_mittente, ls_nome_mittente, ls_dest_validi, "", ls_oggetto, ls_testo, ls_html, ls_allegati, ls_file_log)
	end if
	if ls_esito_net = "OK" then li_rc = 1 else li_rc = -1
else
	//STARTTLS (587, 25): SMTPClient nativo
	lnv_smtp = create SMTPClient
	lnv_smtp.Host = ls_server
	lnv_smtp.Port = ll_porta
	//ssl come in Nitatron: codice SecureProtocol (0 AUTO, 1 TLS 1.0, 2 TLS 1.1, 3 TLS 1.2, 4 TLS 1.3) sempre con STARTTLS;
	//valori vecchi: SSL/TLS = cifrato automatico, NONE = in chiaro
	if isnumber(ls_ssl) then
		lnv_smtp.EnableTLS = true
		lnv_smtp.SecureProtocol = integer(ls_ssl)
	elseif ls_ssl = "NONE" then
		lnv_smtp.EnableTLS = false
		lnv_smtp.SecureProtocol = 0
	else
		lnv_smtp.EnableTLS = true
		lnv_smtp.SecureProtocol = 0
	end if
	//auth come in Nitatron: codice AuthType (0 Auto, 1 GSSAPI, 2 LOGIN, 3 NTLM, 4 PLAIN, 5 XOAUTH2); Y = Auto
	if ls_auth <> "N" then
		if isnumber(ls_auth) then
			lnv_smtp.AuthType = integer(ls_auth)
		else
			lnv_smtp.AuthType = 0
		end if
		lnv_smtp.UserName = ls_uid
		lnv_smtp.Password = ls_pwd
	end if
	lnv_smtp.Message.SetSender(ls_mittente, ls_nome_mittente)
	lnv_smtp.Message.Subject = ls_oggetto
	lnv_smtp.Message.Encoding = "UTF-8"
	lnv_smtp.Message.TextBody = ls_testo
	if ls_html <> "" then lnv_smtp.Message.HTMLBody = ls_html
	ls_indirizzi = ls_vuoto
	li_n = wf_dividi(ls_dest_validi, ";", ls_indirizzi)
	for i = 1 to li_n
		lnv_smtp.Message.AddRecipient(ls_indirizzi[i])
	next
	ls_indirizzi = ls_vuoto
	li_n = wf_dividi(ls_allegati, ";", ls_indirizzi)
	for i = 1 to li_n
		if ls_indirizzi[i] <> "" then lnv_smtp.Message.AddAttachment(ls_indirizzi[i])
	next
	if ls_file_log <> "" then lnv_smtp.LogFile(ls_file_log, true)
	li_rc = lnv_smtp.Send()
	destroy lnv_smtp
	ls_esito_net = "codice " + string(li_rc)
	//20261203 RIPIEGO: se lo SMTPClient di PB fallisce si riprova con la DLL MailKit
	//(NONE resta in chiaro, altrimenti AUTO = STARTTLS se il server lo offre); log a parte, senza password
	if li_rc <> 1 then
		ls_file_log_dll = ""
		if ls_file_log <> "" then ls_file_log_dll = f_cartella_sultak() + "\log\mailkit_log.txt"
		if ls_ssl = "NONE" then
			ls_esito_dll = wf_invia_mailkit(ls_server, ll_porta, "NONE", ls_uid, ls_pwd, ls_mittente, ls_nome_mittente, ls_dest_validi, "", ls_oggetto, ls_testo, ls_html, ls_allegati, ls_file_log_dll)
		else
			ls_esito_dll = wf_invia_mailkit(ls_server, ll_porta, "AUTO", ls_uid, ls_pwd, ls_mittente, ls_nome_mittente, ls_dest_validi, "", ls_oggetto, ls_testo, ls_html, ls_allegati, ls_file_log_dll)
		end if
		if ls_esito_dll = "OK" then
			li_rc = 1
			ls_via = "~r~n(con MailKit: PowerBuilder aveva dato " + ls_esito_net + ")"
		else
			ls_esito_net = "PowerBuilder " + ls_esito_net + "; MailKit: " + ls_esito_dll
		end if
	end if
end if

if li_rc = 1 then
	dw_3.setitem(ll_riga_testa, "invio_ok", "S")
	ls_esito = "Inviata!" + ls_via
	if ll_dest_scartati > 0 then ls_esito += "~r~n(" + string(ll_dest_scartati) + " indirizzi scartati perche' non validi)"
else
	dw_3.setitem(ll_riga_testa, "invio_ok", "N")
end if
if dw_3.update() = 1 then
	commit;
else
	rollback;
	messagebox("Attenzione!", "Esito dell invio NON registrato: " + sqlca.sqlerrtext)
end if

if li_rc = 1 then
	MessageBox("Invio", ls_esito)
	if left(is_tipo_ae, 2) = "TD" then
		f_salva_invio(il_id_doc)
		post close(parent)
	end if
else
	ls_errore = "La mail NON e' stata inviata (" + ls_esito_net + ")."
	if ls_file_log <> "" then
		ls_errore += "~r~nDettagli in " + ls_file_log
	else
		ls_errore += "~r~nPer i dettagli spuntare il file di log e riprovare."
	end if
	MessageBox("Invio", ls_errore, StopSign!)
end if
end event

type pb_1 from picturebutton within w_invia_mail_new
integer x = 1422
integer y = 1592
integer width = 411
integer height = 108
integer taborder = 190
boolean bringtotop = true
integer textsize = -10
integer weight = 400
fontcharset fontcharset = ansi!
fontpitch fontpitch = variable!
fontfamily fontfamily = swiss!
string facename = "Arial"
string text = "Controlla XML"
boolean originalsize = true
long backcolor = 65535
end type

event clicked;//20261215 controlla il file XML della fattura allegata (schema ufficiale e conti dello SdI) prima dell invio.
//Senza XML fra gli allegati lo si sceglie da C:\sultak\fat_elettronica.
string ls_path, ls_file
integer li_ret
long ll_id

ls_path = wf_xml_allegato()
ll_id = il_id_doc
if isnull(ll_id) then ll_id = 0
if ls_path = "" then
	ll_id = 0
	ls_path = "C:\sultak\fat_elettronica\"
	li_ret = GetFileOpenName("Fattura elettronica da controllare", ls_path, ls_file, "xml", "File XML (*.xml),*.xml,Tutti i file (*.*),*.*", "C:\sultak\fat_elettronica")
	if li_ret <> 1 then return
end if
if lower(right(ls_path, 4)) = ".p7m" then
	messagebox("Controlla XML", "Il file firmato (.p7m) non si controlla: controllare l'XML prima della firma.", Information!)
	return
end if
SetPointer(HourGlass!)
f_controlla_fat_e(ls_path, ll_id, false)
end event

type pb_2 from picturebutton within w_invia_mail_new
integer x = 1851
integer y = 1592
integer width = 411
integer height = 108
integer taborder = 70
boolean bringtotop = true
integer textsize = -10
integer weight = 400
fontcharset fontcharset = ansi!
fontpitch fontpitch = variable!
fontfamily fontfamily = swiss!
string facename = "Arial"
string text = "Vedi XML"
boolean originalsize = true
long backcolor = 65535
end type

event clicked;//20261215 apre nel visualizzatore la fattura allegata (se non c'e' la si sceglie: f_vedi_fattura_fe)
f_vedi_fattura_fe(wf_xml_allegato())
end event

