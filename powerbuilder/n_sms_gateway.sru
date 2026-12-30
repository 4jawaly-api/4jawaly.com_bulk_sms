$PBExportHeader$n_sms_gateway.sru
forward
global type n_sms_gateway from nonvisualobject
end type
end forward

global type n_sms_gateway from nonvisualobject autoinstantiate
end type

type variables
// API Configuration
Private String is_api_key = ""
Private String is_api_secret = ""
Private String is_base_url = "https://api-sms.4jawaly.com/api/v1/"
Private String is_default_sender = ""
Private Integer ii_timeout = 30

// HTTP Object
Private OLEObject iole_http
Private Boolean ib_initialized = False

// Last Error
Public String is_last_error = ""
end variables

forward prototypes
public function integer of_initialize ()
public function string of_base64_encode (string as_text)
public function string of_http_request (string as_method, string as_endpoint, string as_body)
public subroutine of_set_credentials (string as_api_key, string as_api_secret)
public subroutine of_set_sender (string as_sender)
public function string of_get_last_error ()
public function string of_replace_all (string as_input, string as_old, string as_new)
public function string of_json_escape (string as_input)
end prototypes

public function string of_replace_all (string as_input, string as_old, string as_new);
Long ll_pos
If Len(as_old) = 0 Then Return as_input
ll_pos = Pos(as_input, as_old)
Do While ll_pos > 0
    as_input = Replace(as_input, ll_pos, Len(as_old), as_new)
    ll_pos = Pos(as_input, as_old, ll_pos + Len(as_new))
Loop
Return as_input
end function

public function string of_json_escape (string as_input);
String ls_slash
ls_slash = Char(92)
as_input = of_replace_all(as_input, ls_slash, ls_slash + ls_slash)
as_input = of_replace_all(as_input, Char(34), ls_slash + Char(34))
as_input = of_replace_all(as_input, "~r", ls_slash + "r")
as_input = of_replace_all(as_input, "~n", ls_slash + "n")
as_input = of_replace_all(as_input, "~t", ls_slash + "t")
Return as_input
end function

public function integer of_initialize ();// Initialize HTTP Object

Try
    iole_http = CREATE OLEObject
    If iole_http.ConnectToNewObject("MSXML2.ServerXMLHTTP.6.0") <> 0 Then
        is_last_error = "MSXML 6 is unavailable"
        Return -1
    End If
    ib_initialized = True
    Return 1
Catch (OLERuntimeError ex)
    is_last_error = "Failed to initialize HTTP object: " + ex.Description
    Return -1
End Try

end function

public function string of_base64_encode (string as_text);// Base64 Encode

String ls_result
OLEObject lole_dom, lole_node

Try
    lole_dom = CREATE OLEObject
    lole_dom.ConnectToNewObject("MSXML2.DOMDocument.6.0")
    
    lole_node = lole_dom.createElement("b64")
    lole_node.dataType = "bin.base64"
    lole_node.nodeTypedValue = Blob(as_text, EncodingUTF8!)
    ls_result = of_replace_all(of_replace_all(String(lole_node.text), "~r", ""), "~n", "")
    
    DESTROY lole_node
    DESTROY lole_dom
Catch (OLERuntimeError ex)
    ls_result = ""
    is_last_error = "Failed to encode Base64: " + ex.Description
End Try

Return ls_result

end function

public function string of_http_request (string as_method, string as_endpoint, string as_body);// Send HTTP Request

String ls_response, ls_url, ls_auth

is_last_error = ""
If Len(Trim(is_api_key)) = 0 Or Len(Trim(is_api_secret)) = 0 Then
    is_last_error = "API credentials required"
    Return '{"error":"API credentials required"}'
End If
If Not ib_initialized Then
    If of_initialize() < 0 Then
        Return '{"error": "' + of_json_escape(is_last_error) + '"}'
    End If
End If

ls_url = is_base_url + as_endpoint

// Create Authorization Token
ls_auth = "Basic " + of_base64_encode(is_api_key + ":" + is_api_secret)

Try
    iole_http.setTimeouts(ii_timeout * 1000, ii_timeout * 1000, ii_timeout * 1000, ii_timeout * 1000)
    iole_http.open(as_method, ls_url, False)
    iole_http.setRequestHeader("Content-Type", "application/json")
    iole_http.setRequestHeader("Accept", "application/json")
    iole_http.setRequestHeader("Authorization", ls_auth)
    
    If as_method = "POST" And Len(as_body) > 0 Then
        iole_http.send(as_body)
    Else
        iole_http.send()
    End If
    
    ls_response = String(iole_http.responseText)
    If Long(iole_http.status) < 200 Or Long(iole_http.status) >= 300 Then
        is_last_error = "HTTP " + String(iole_http.status)
        Return '{"error":"' + of_json_escape(is_last_error) + '"}'
    End If
    
Catch (OLERuntimeError ex)
    ls_response = '{"error": "' + of_json_escape(ex.Description) + '"}'
    is_last_error = ex.Description
End Try

Return ls_response

end function

public subroutine of_set_credentials (string as_api_key, string as_api_secret);// Set API Credentials

is_api_key = as_api_key
is_api_secret = as_api_secret

end subroutine

public subroutine of_set_sender (string as_sender);// Set Default Sender Name

is_default_sender = as_sender

end subroutine

public function string of_get_last_error ();// Get Last Error

Return is_last_error

end function

on n_sms_gateway.create
call super::create
TriggerEvent( this, "constructor" )
end on

on n_sms_gateway.destroy
TriggerEvent( this, "destructor" )
If IsValid(iole_http) Then
    iole_http.DisconnectObject()
    DESTROY iole_http
End If
call super::destroy
end on
