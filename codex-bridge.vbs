Option Explicit

Dim args, payload, i
Dim shell, fso, baseDir, queueDir, payloadFile
Dim stream, command

Set args = WScript.Arguments

If args.Count < 1 Then
    WScript.Quit 1
End If

payload = args(0)

For i = 1 To args.Count - 1
    payload = payload & " " & args(i)
Next

Set shell = CreateObject("WScript.Shell")
Set fso = CreateObject("Scripting.FileSystemObject")

baseDir = shell.ExpandEnvironmentStrings("%LOCALAPPDATA%") & "\AI-Notifier"
queueDir = baseDir & "\queue"

If Not fso.FolderExists(baseDir) Then
    fso.CreateFolder baseDir
End If

If Not fso.FolderExists(queueDir) Then
    fso.CreateFolder queueDir
End If

payloadFile = queueDir & "\" & fso.GetTempName

Set stream = CreateObject("ADODB.Stream")
stream.Type = 2
stream.Charset = "utf-8"
stream.Open
stream.WriteText payload
stream.SaveToFile payloadFile, 2
stream.Close

command = "powershell.exe -NoProfile -ExecutionPolicy Bypass -STA -File " & _
          """C:\AI-Notifier\notify.ps1"" -Source Codex -PayloadFile " & _
          """" & payloadFile & """"

shell.Run command, 0, False
