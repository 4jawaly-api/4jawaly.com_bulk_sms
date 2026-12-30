# Visual Basic 6

The project in `VB-Example` requires the **32-bit jawalySms COM component** and its dependencies on Windows. Obtain the matching [original OCX_Dll package](https://github.com/4jawalycom/4jawaly.com_bulk_sms/tree/534e4f8fc35f47f675f0c584b0c049a04050939d/VB6/OCX_Dll) from a trusted source, review it and follow the vendor’s registration instructions. The binaries are external to this source copy.

Place the registered type library at `VB6/OCX_Dll/jawalySms.tlb` or select it under **Project → References**. Open `VB-Example/SendSMS.vbp`, enter the API credentials, and choose **Get Senders**. **Send SMS** submits a live message after confirmation. The example expects the comma-separated sender list supported by this type library.
