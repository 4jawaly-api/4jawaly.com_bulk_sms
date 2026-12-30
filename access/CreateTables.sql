CREATE TABLE tblSMSLog (
    ID AUTOINCREMENT PRIMARY KEY,
    [Message] MEMO,
    [Numbers] MEMO,
    [Sender] TEXT(255),
    [Response] MEMO,
    [SendDate] DATETIME
);
