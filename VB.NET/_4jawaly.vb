Imports API_Example_VB.API_Example.Models
Imports Jawaly

Namespace API_Example_VB
    Public Module _4jawaly
        Public Function Send4jawaly(App_key As String, App_secret As String, SenderName As String, Mobiles As String, message As String) As String
            Try
                Dim result = SmsApi.Send(App_key, App_secret, SenderName, Mobiles, message).GetAwaiter().GetResult()
                Return "تم قبول الطلب. job_id: " & result("job_id").ToString()
            Catch ex As Exception
                Return "Error: " & ex.Message
            End Try
        End Function

        Public Function GetSenders4jawaly(App_key As String, App_secret As String) As Sender
            Try
                Dim result = SmsApi.Senders(App_key, App_secret).GetAwaiter().GetResult()
                Return result.ToObject(Of Sender)()
            Catch ex As Exception
                Return Nothing
            End Try
        End Function

        Public Function GetBalance(App_key As String, App_secret As String) As String
            Try
                Dim result = SmsApi.Balance(App_key, App_secret).GetAwaiter().GetResult()
                If result("total_balance") Is Nothing Then Return "Balance unavailable"
                Return "Balance: " & result("total_balance").ToString()
            Catch ex As Exception
                Return "Error: " & ex.Message
            End Try
        End Function
    End Module
End Namespace
