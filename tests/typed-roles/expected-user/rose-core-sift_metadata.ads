package Rose.Core.Sift_Metadata is

   Text : constant String :=
     "rose-command 1"
     & ASCII.LF
     & "command Rose.Core.Sift"
     & ASCII.LF
     & "name sift"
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
     & "help-footer Full documentation: help sift"
     & ASCII.LF
     & "summary Keep the items of a catalogue that are large enough."
     & ASCII.LF
     & "role Standard_Input"
     & ASCII.LF
     & "role Standard_Output"
     & ASCII.LF
     & "role Standard_Error"
     & ASCII.LF
     & "stream input 0 Catalogue.Item_Info 16#E3C1_F4E1_11CC_2B83#"
     & ASCII.LF
     & "member Standard_Input 0"
     & ASCII.LF
     & "stream output 1 Catalogue.Item_Info 16#E3C1_F4E1_11CC_2B83#"
     & ASCII.LF
     & "member Standard_Output 1"
     & ASCII.LF
     & "stream error 2"
     & ASCII.LF
     & "member Standard_Error 2"
     & ASCII.LF
     & "argument Least"
     & ASCII.LF
     & "type Natural"
     & ASCII.LF
     & "place word 0"
     & ASCII.LF
     & "default 0"
     & ASCII.LF
     & "help the smallest size kept"
     & ASCII.LF
     with Linker_Section => ".rose_command";

end Rose.Core.Sift_Metadata;
