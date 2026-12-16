package Rose.Core.Quiet_Metadata is

   Text : constant String :=
     "rose-command 1"
     & ASCII.LF
     & "command Rose.Core.Quiet"
     & ASCII.LF
     & "name quiet"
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
     & "help-footer Full documentation: help quiet"
     & ASCII.LF
     & "summary Wait without being interrupted."
     & ASCII.LF
     & "role Handle_Signal"
     & ASCII.LF
     & "system handle-signal 0"
     & ASCII.LF
     & "member Handle_Signal 0"
     & ASCII.LF
     & "argument Name"
     & ASCII.LF
     & "type String"
     & ASCII.LF
     & "place item 1"
     & ASCII.LF
     & "help what to wait for"
     & ASCII.LF
     with Linker_Section => ".rose_command";

end Rose.Core.Quiet_Metadata;
