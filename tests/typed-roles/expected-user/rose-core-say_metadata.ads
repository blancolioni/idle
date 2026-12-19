package Rose.Core.Say_Metadata is

   Text : constant String :=
     "rose-command 1"
     & ASCII.LF
     & "command Rose.Core.Say"
     & ASCII.LF
     & "name say"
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
     & "help-footer Full documentation: help say"
     & ASCII.LF
     & "summary Say something."
     & ASCII.LF
     & "role Standard_Output"
     & ASCII.LF
     & "stream output 0 Code_Point"
     & ASCII.LF
     & "member Standard_Output 0"
     & ASCII.LF
     & "argument Count"
     & ASCII.LF
     & "type Natural"
     & ASCII.LF
     & "place word 0"
     & ASCII.LF
     & "default 1"
     & ASCII.LF
     & "help the number of times to say it"
     & ASCII.LF
     with Linker_Section => ".rose_command";

end Rose.Core.Say_Metadata;
