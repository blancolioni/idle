package Rose.Core.Peek_Metadata is

   Text : constant String :=
     "rose-command 1"
     & ASCII.LF
     & "command Rose.Core.Peek"
     & ASCII.LF
     & "name peek"
     & ASCII.LF
     & "package Rose.Core"
     & ASCII.LF
     & "title Rose core utilities"
     & ASCII.LF
     & "version 0.1.0"
     & ASCII.LF
     & "copyright Copyright (C) 2026 The Rose authors"
     & ASCII.LF
     & "authors Fraser Wilson"
     & ASCII.LF
     & "license License GPLv3+: GNU GPL version 3 or later.\nThis "
     & "is free software: you are free to change and redistribute "
     & "it.\nThere is NO WARRANTY, to the extent permitted by law."
     & ASCII.LF
     & "help-footer Full documentation: help peek"
     & ASCII.LF
     & "summary Show the time log, if sudo names time."
     & ASCII.LF
     & "role Standard_Error"
     & ASCII.LF
     & "role Time_Log"
     & ASCII.LF
     & "stream error 0"
     & ASCII.LF
     & "member Standard_Error 0"
     & ASCII.LF
     & "cap Time_Log Stream_Writer 1"
     & ASCII.LF
     & "member Time_Log 1"
     & ASCII.LF
     & "category Time_Log time"
     & ASCII.LF
     & "optional Time_Log"
     & ASCII.LF
     with Linker_Section => ".rose_command";

end Rose.Core.Peek_Metadata;
