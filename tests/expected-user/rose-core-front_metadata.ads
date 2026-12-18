package Rose.Core.Front_Metadata is

   Text : constant String :=
     "rose-command 1"
     & ASCII.LF
     & "command Rose.Core.Front"
     & ASCII.LF
     & "name front"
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
     & "help-footer Full documentation: help front"
     & ASCII.LF
     & "summary Run lines with an interpreter."
     & ASCII.LF
     & "argument Target"
     & ASCII.LF
     & "type interface Directory"
     & ASCII.LF
     & "place cap 0"
     & ASCII.LF
     & "interrupt cap 1"
     & ASCII.LF
     & "help what runs each line"
     & ASCII.LF
     & "argument Home"
     & ASCII.LF
     & "type interface Directory"
     & ASCII.LF
     & "place cap 2"
     & ASCII.LF
     & "help where it starts"
     & ASCII.LF
     with Linker_Section => ".rose_command";

end Rose.Core.Front_Metadata;
