package Rose.Core.Index_Metadata is

   Text : constant String :=
     "rose-command 1"
     & ASCII.LF
     & "command Rose.Core.Index"
     & ASCII.LF
     & "name index"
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
     & "help-footer Full documentation: help index"
     & ASCII.LF
     & "summary Write an index of the catalogue."
     & ASCII.LF
     & "role Standard_Output"
     & ASCII.LF
     & "stream output 0 Catalogue.Item_Info 16#E3C1_F4E1_11CC_2B83#"
     & ASCII.LF
     & "member Standard_Output 0"
     & ASCII.LF
     & "argument Count"
     & ASCII.LF
     & "type Natural"
     & ASCII.LF
     & "place word 0"
     & ASCII.LF
     & "default 3"
     & ASCII.LF
     & "help the number of items"
     & ASCII.LF
     with Linker_Section => ".rose_command";

end Rose.Core.Index_Metadata;
