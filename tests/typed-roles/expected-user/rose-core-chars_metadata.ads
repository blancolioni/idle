package Rose.Core.Chars_Metadata is

   Text : constant String :=
     "rose-command 1"
     & ASCII.LF
     & "command Rose.Core.Chars"
     & ASCII.LF
     & "name chars"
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
     & "help-footer Full documentation: help chars"
     & ASCII.LF
     & "summary Count the characters of a text."
     & ASCII.LF
     & "argument Input"
     & ASCII.LF
     & "type interface Stream_Reader"
     & ASCII.LF
     & "carries Code_Point"
     & ASCII.LF
     & "place cap 0"
     & ASCII.LF
     & "default Standard_Input"
     & ASCII.LF
     & "help the text, or standard input"
     & ASCII.LF
     & "argument Output"
     & ASCII.LF
     & "type interface Stream_Writer"
     & ASCII.LF
     & "carries Code_Point"
     & ASCII.LF
     & "place cap 1"
     & ASCII.LF
     & "default Standard_Output"
     & ASCII.LF
     & "help where to write the count, or standard output"
     & ASCII.LF
     with Linker_Section => ".rose_command";

end Rose.Core.Chars_Metadata;
