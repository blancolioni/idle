with Rose.Objects;

package Rose.Interfaces.Slices is

   Slices_Interface      : constant Rose.Objects.Endpoint_Id :=
     16#B346_3874_E369_50C6#;

   Read_Endpoint         : constant Rose.Objects.Endpoint_Id :=
     16#6B86_90A1_9044_98DE#;

   Read_Storage_Endpoint : constant Rose.Objects.Endpoint_Id :=
     16#8F9F_7198_AD9E_98FA#;

   Read_Count_Endpoint   : constant Rose.Objects.Endpoint_Id :=
     16#1717_CC56_C572_23FE#;

   Position_Endpoint     : constant Rose.Objects.Endpoint_Id :=
     16#2F32_00F0_D5B0_1627#;

   Read_Index            : constant := 0;

   Read_Storage_Index    : constant := 1;

   Read_Count_Index      : constant := 2;

   Position_Index        : constant := 3;

   Subprogram_Count      : constant := 4;

end Rose.Interfaces.Slices;
