with Rose.Capabilities;
with Rose.Objects;

package Rose.Interfaces.Files.Directory is

   Directory_Interface  : constant Rose.Objects.Endpoint_Id :=
     16#287F_188F_36A1_0F16#;

   Entry_Count_Endpoint : constant Rose.Objects.Endpoint_Id :=
     16#C3F6_A9A8_1247_E091#;

   Entry_Count_Index    : constant := 0;

   Subprogram_Count     : constant := 1;

   type Directory_Object is limited interface;

   function Directory_Cap
     (Item : in out Directory_Object)
      return Rose.Capabilities.Capability is abstract;

   function Entry_Count
     (Item : in out Directory_Object)
      return Natural is abstract;

end Rose.Interfaces.Files.Directory;
