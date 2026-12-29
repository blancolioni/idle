with Rose.Capabilities;
with Rose.Interfaces.Long_Ancestor_Interface_Name;
with Rose.Objects;
with Rose.Words;

package Rose.Interfaces.Long_Descendant_Interface_Name is

   Long_Ancestor_Interface_Name_Interface   : constant Rose.Objects
     .Endpoint_Id :=
     16#4AEB_F290_1D94_4002#;

   Long_Descendant_Interface_Name_Interface : constant Rose.Objects
     .Endpoint_Id :=
     16#473D_2E86_19E7_64A1#;

   Reset_Endpoint                           : constant Rose.Objects
     .Endpoint_Id :=
     16#21D2_0F70_6253_E9F1#;

   Value_Endpoint                           : constant Rose.Objects
     .Endpoint_Id :=
     16#27B9_0569_EBF7_304E#;

   Reset_Index                              : constant := 0;

   Value_Index                              : constant := 1;

   Subprogram_Count                         : constant := 2;

   type Long_Descendant_Interface_Name_Object is limited interface
     and Rose.Interfaces.Long_Ancestor_Interface_Name
       .Long_Ancestor_Interface_Name_Object;

   function Long_Descendant_Interface_Name_Cap
     (Item : in out Long_Descendant_Interface_Name_Object)
      return Rose.Capabilities.Capability is abstract;

   function Value
     (Item : in out Long_Descendant_Interface_Name_Object)
      return Rose.Words.Word is abstract;

end Rose.Interfaces.Long_Descendant_Interface_Name;
