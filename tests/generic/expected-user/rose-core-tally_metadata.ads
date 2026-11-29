package Rose.Core.Tally_Metadata is

   Text : constant String :=
     "rose-command 1"
     & ASCII.LF
     & "command Rose.Core.Tally"
     & ASCII.LF
     & "name tally"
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
     & "help-footer Full documentation: help tally"
     & ASCII.LF
     & "summary Count the items of a catalogue."
     & ASCII.LF
     & "argument Input"
     & ASCII.LF
     & "type interface Stream_Reader"
     & ASCII.LF
     & "carries Catalogue.Item_Info 16#E3C1_F4E1_11CC_2B83#"
     & ASCII.LF
     & "place cap 0"
     & ASCII.LF
     & "default Standard_Input"
     & ASCII.LF
     & "help the catalogue, or standard input"
     & ASCII.LF
     & "argument Output"
     & ASCII.LF
     & "type interface Stream_Writer"
     & ASCII.LF
     & "place cap 1"
     & ASCII.LF
     & "default Standard_Output"
     & ASCII.LF
     & "help where to write the count, or standard output"
     & ASCII.LF
     with Linker_Section => ".rose_command";

end Rose.Core.Tally_Metadata;
