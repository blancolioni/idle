package Rose.Core.Since_Metadata is

   Text : constant String :=
     "rose-command 1"
     & ASCII.LF
     & "command Rose.Core.Since"
     & ASCII.LF
     & "name since"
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
     & "help-footer Full documentation: help since"
     & ASCII.LF
     & "summary Keep the records stamped after a time."
     & ASCII.LF
     & "parameter T Stamps.Dated"
     & ASCII.LF
     & "argument Least"
     & ASCII.LF
     & "type Natural"
     & ASCII.LF
     & "place word 0"
     & ASCII.LF
     & "help the earliest stamp kept"
     & ASCII.LF
     & "argument Input"
     & ASCII.LF
     & "type interface Stream_Reader"
     & ASCII.LF
     & "carries T"
     & ASCII.LF
     & "place cap 0"
     & ASCII.LF
     & "default Standard_Input"
     & ASCII.LF
     & "help the list to filter, or standard input"
     & ASCII.LF
     & "argument Output"
     & ASCII.LF
     & "type interface Stream_Writer"
     & ASCII.LF
     & "carries T"
     & ASCII.LF
     & "place cap 1"
     & ASCII.LF
     & "default Standard_Output"
     & ASCII.LF
     & "help the file to write, or standard output"
     & ASCII.LF
     & "argument T_View"
     & ASCII.LF
     & "type String"
     & ASCII.LF
     & "view T"
     & ASCII.LF
     & "place item 1"
     & ASCII.LF
     & "help T_View (no help)"
     & ASCII.LF
     with Linker_Section => ".rose_command";

end Rose.Core.Since_Metadata;
