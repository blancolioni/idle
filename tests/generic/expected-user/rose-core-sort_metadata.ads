package Rose.Core.Sort_Metadata is

   Text : constant String :=
     "rose-command 1"
     & ASCII.LF
     & "command Rose.Core.Sort"
     & ASCII.LF
     & "name sort"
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
     & "help-footer Full documentation: help sort"
     & ASCII.LF
     & "summary Sort a list of records by one of their fields."
     & ASCII.LF
     & "parameter T"
     & ASCII.LF
     & "argument Key"
     & ASCII.LF
     & "type String"
     & ASCII.LF
     & "field T"
     & ASCII.LF
     & "place item 1"
     & ASCII.LF
     & "help the field to sort by"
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
     & "help the list to sort, or standard input"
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
     & "argument Descending"
     & ASCII.LF
     & "type Boolean"
     & ASCII.LF
     & "place word 0"
     & ASCII.LF
     & "default False"
     & ASCII.LF
     & "short r"
     & ASCII.LF
     & "help largest first"
     & ASCII.LF
     with Linker_Section => ".rose_command";

end Rose.Core.Sort_Metadata;
