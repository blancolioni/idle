package Rose.Core.Transcript_Metadata is

   Text : constant String :=
     "rose-command 1"
     & ASCII.LF
     & "command Rose.Core.Transcript"
     & ASCII.LF
     & "name transcript"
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
     & "help-footer Full documentation: help transcript"
     & ASCII.LF
     & "summary Write a transcript."
     & ASCII.LF
     & "argument Output"
     & ASCII.LF
     & "type interface Stream_Writer"
     & ASCII.LF
     & "place cap 0"
     & ASCII.LF
     & "default Standard_Output"
     & ASCII.LF
     & "as-interface true"
     & ASCII.LF
     & "help where to write, or standard output"
     & ASCII.LF
     with Linker_Section => ".rose_command";

end Rose.Core.Transcript_Metadata;
