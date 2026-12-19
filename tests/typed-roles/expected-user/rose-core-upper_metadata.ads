package Rose.Core.Upper_Metadata is

   Text : constant String :=
     "rose-command 1"
     & ASCII.LF
     & "command Rose.Core.Upper"
     & ASCII.LF
     & "name upper"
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
     & "help-footer Full documentation: help upper"
     & ASCII.LF
     & "summary Write standard input in upper case."
     & ASCII.LF
     & "role Standard_Input"
     & ASCII.LF
     & "role Standard_Output"
     & ASCII.LF
     & "role Standard_Error"
     & ASCII.LF
     & "stream input 0 Code_Point"
     & ASCII.LF
     & "member Standard_Input 0"
     & ASCII.LF
     & "stream output 1 Code_Point"
     & ASCII.LF
     & "member Standard_Output 1"
     & ASCII.LF
     & "stream error 2"
     & ASCII.LF
     & "member Standard_Error 2"
     & ASCII.LF
     with Linker_Section => ".rose_command";

end Rose.Core.Upper_Metadata;
