Option Compare Database
Option Explicit

Private Const BASE_URL As String = "https://api-sms.4jawaly.com/api/v1/account/area/"
Private m_AppID As String
Private m_AppSecret As String

Public Sub InitializeService(ByVal AppID As String, ByVal AppSecret As String)
    m_AppID = AppID
    m_AppSecret = AppSecret
End Sub

Private Function JsonString(ByVal value As String) As String
    Dim i As Long, ch As String, result As String
    For i = 1 To Len(value)
        ch = Mid$(value, i, 1)
        Select Case AscW(ch)
            Case 34, 92
                result = result & Chr$(92) & ch
            Case 0 To 31
                result = result & Chr$(92) & "u" & Right$("0000" & Hex$(AscW(ch)), 4)
            Case Else
                result = result & ch
        End Select
    Next i
    JsonString = Chr$(34) & result & Chr$(34)
End Function

Private Function Base64Encode(ByVal value As String) As String
    Dim node As Object, data() As Byte
    data = StrConv(value, vbFromUnicode)
    Set node = CreateObject("MSXML2.DOMDocument.6.0").createElement("b64")
    node.DataType = "bin.base64"
    node.nodeTypedValue = data
    Base64Encode = Replace(Replace(node.Text, vbCr, ""), vbLf, "")
End Function

Private Function Request(ByVal endpoint As String, Optional ByVal body As String = "") As String
    On Error GoTo Failed
    If Len(m_AppID) = 0 Or Len(m_AppSecret) = 0 Then
        Request = "Error: InitializeService must be called first"
        Exit Function
    End If
    Dim http As Object
    Set http = CreateObject("MSXML2.ServerXMLHTTP.6.0")
    With http
        .setTimeouts 10000, 10000, 30000, 30000
        .Open IIf(Len(body) > 0, "POST", "GET"), BASE_URL & endpoint, False
        .setRequestHeader "Accept", "application/json"
        .setRequestHeader "Authorization", "Basic " & Base64Encode(m_AppID & ":" & m_AppSecret)
        If Len(body) > 0 Then
            .setRequestHeader "Content-Type", "application/json; charset=utf-8"
            .send body
        Else
            .send
        End If
        Request = .responseText
        If .Status < 200 Or .Status >= 300 Then Request = "Error: " & .Status & " - " & Request
    End With
    Exit Function
Failed:
    Request = "Error: " & Err.Description
End Function

Public Function SendSMS(ByVal Message As String, ByVal Numbers As String, ByVal Sender As String) As String
    Dim parts() As String, i As Long, body As String, result As String
    SendSMS = "Error: Enter message, numbers and sender"
    If Len(Trim$(Message)) = 0 Or Len(Trim$(Sender)) = 0 Or Len(Trim$(Numbers)) = 0 Then Exit Function
    parts = Split(Numbers, ",")
    For i = 0 To UBound(parts)
        If Len(Trim$(parts(i))) = 0 Then Exit Function
        parts(i) = JsonString(Trim$(parts(i)))
    Next i
    body = "{""messages"":[{""text"":" & JsonString(Message) & _
           ",""numbers"":[" & Join(parts, ",") & "],""sender"":" & JsonString(Sender) & "}]}"
    result = Request("sms/send", body)
    SendSMS = result
    If Left$(result, 6) = "Error:" Then Exit Function

    ' Logging is independent of submission. Never repeat an SMS on a database error.
    On Error GoTo LogFailed
    Dim rows As Object
    Set rows = CurrentDb.OpenRecordset("tblSMSLog", 2)
    With rows
        .AddNew
        .Fields("Message") = Message
        .Fields("Numbers") = Numbers
        .Fields("Sender") = Sender
        .Fields("Response") = result
        .Fields("SendDate") = Now()
        .Update
        .Close
    End With
    Exit Function
LogFailed:
    Debug.Print "Log write failed. Verify the original job before retrying."
End Function

Public Function CheckBalance() As String
    CheckBalance = Request("me/packages?is_active=1&return_collection=1")
End Function

Public Function GetSenders() As String
    GetSenders = Request("senders?status=1")
End Function
