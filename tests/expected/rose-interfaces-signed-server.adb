with Rose.Invocation;
with Rose.System_Calls;

package body Rose.Interfaces.Signed.Server is

   Server_Instance  : Rose.Server.Server_Instance;

   Local_Clamp      : Clamp_Handler;

   Clamp_Cap        : Rose.Capabilities.Capability :=
     Rose.Capabilities.Null_Capability;

   Local_Position   : Position_Handler;

   Position_Cap     : Rose.Capabilities.Capability :=
     Rose.Capabilities.Null_Capability;

   Local_Offset     : Offset_Handler;

   Offset_Cap       : Rose.Capabilities.Capability :=
     Rose.Capabilities.Null_Capability;

   Local_Difference : Difference_Handler;

   Difference_Cap   : Rose.Capabilities.Capability :=
     Rose.Capabilities.Null_Capability;

   Local_Bounds     : Bounds_Handler;

   Bounds_Cap       : Rose.Capabilities.Capability :=
     Rose.Capabilities.Null_Capability;

   Published_Cap    : Rose.Capabilities.Capability :=
     Rose.Capabilities.Null_Capability;

   Local_Owns       : Owns_Function := null;

   ---------------------
   -- Owns_Identifier --
   ---------------------

   function Owns_Identifier
     (Identifier : Rose.Objects.Capability_Identifier)
      return Boolean
   is (Local_Owns = null or else Local_Owns (Identifier));

   procedure Handle_Get_Signed_Interface
     (Parameters : in out Rose.Invocation.Invocation_Record);

   procedure Handle_Clamp
     (Parameters : in out Rose.Invocation.Invocation_Record);

   procedure Handle_Position
     (Parameters : in out Rose.Invocation.Invocation_Record);

   procedure Handle_Offset
     (Parameters : in out Rose.Invocation.Invocation_Record);

   procedure Handle_Difference
     (Parameters : in out Rose.Invocation.Invocation_Record);

   procedure Handle_Bounds
     (Parameters : in out Rose.Invocation.Invocation_Record);

   ----------------------
   -- Attach_Interface --
   ----------------------

   procedure Attach_Interface
     (Server_Context : in out Rose.Server.Server_Context;
      Clamp          : Clamp_Handler;
      Position       : Position_Handler;
      Offset         : Offset_Handler;
      Difference     : Difference_Handler;
      Bounds         : Bounds_Handler;
      Instanced      : Boolean := False)
   is
   begin
      Local_Clamp := Clamp;
      Local_Position := Position;
      Local_Offset := Offset;
      Local_Difference := Difference;
      Local_Bounds := Bounds;
      Rose.Server.Register_Handler
        (Server_Context,
         Signed_Interface,
         Handle_Get_Signed_Interface'Access,
         Owns_Identifier'Access);
      if not Instanced then
         Clamp_Cap := Rose.Server.Create_Endpoint (Clamp_Endpoint);
         Position_Cap := Rose.Server.Create_Endpoint (Position_Endpoint);
         Offset_Cap := Rose.Server.Create_Endpoint (Offset_Endpoint);
         Difference_Cap := Rose.Server.Create_Endpoint (Difference_Endpoint);
         Bounds_Cap := Rose.Server.Create_Endpoint (Bounds_Endpoint);
         Rose.Server.Create_Anonymous_Endpoint (Signed_Interface);
      end if;
      Rose.Server.Register_Handler
        (Server_Context,
         Clamp_Endpoint,
         Handle_Clamp'Access,
         Owns_Identifier'Access);
      Rose.Server.Register_Handler
        (Server_Context,
         Position_Endpoint,
         Handle_Position'Access,
         Owns_Identifier'Access);
      Rose.Server.Register_Handler
        (Server_Context,
         Offset_Endpoint,
         Handle_Offset'Access,
         Owns_Identifier'Access);
      Rose.Server.Register_Handler
        (Server_Context,
         Difference_Endpoint,
         Handle_Difference'Access,
         Owns_Identifier'Access);
      Rose.Server.Register_Handler
        (Server_Context,
         Bounds_Endpoint,
         Handle_Bounds'Access,
         Owns_Identifier'Access);
      Rose.Server.Declare_Members
        (Signed_Interface,
         (Clamp_Endpoint,
          Position_Endpoint,
          Offset_Endpoint,
          Difference_Endpoint,
          Bounds_Endpoint));
   end Attach_Interface;

   -------------------
   -- Create_Server --
   -------------------

   procedure Create_Server
     (Server_Context : in out Rose.Server.Server_Context;
      Clamp          : Clamp_Handler;
      Position       : Position_Handler;
      Offset         : Offset_Handler;
      Difference     : Difference_Handler;
      Bounds         : Bounds_Handler;
      Instanced      : Boolean := False)
   is
   begin
      Attach_Interface
        (Server_Context,
         Clamp,
         Position,
         Offset,
         Difference,
         Bounds,
         Instanced);
   end Create_Server;

   --------------------
   -- Get_Bounds_Cap --
   --------------------

   function Get_Bounds_Cap return Rose.Capabilities.Capability is (Bounds_Cap);

   -------------------
   -- Get_Clamp_Cap --
   -------------------

   function Get_Clamp_Cap return Rose.Capabilities.Capability is (Clamp_Cap);

   ------------------------
   -- Get_Difference_Cap --
   ------------------------

   function Get_Difference_Cap
      return Rose.Capabilities.Capability
   is (Difference_Cap);

   --------------------
   -- Get_Offset_Cap --
   --------------------

   function Get_Offset_Cap return Rose.Capabilities.Capability is (Offset_Cap);

   ----------------------
   -- Get_Position_Cap --
   ----------------------

   function Get_Position_Cap
      return Rose.Capabilities.Capability
   is (Position_Cap);

   -------------------
   -- Handle_Bounds --
   -------------------

   procedure Handle_Bounds
     (Parameters : in out Rose.Invocation.Invocation_Record)
   is
      Low  : Standard.Interfaces.Integer_64;
      High : Standard.Interfaces.Integer_64;
   begin
      Local_Bounds (Parameters.Identifier, Low, High);
      Rose.System_Calls.Initialize_Reply (Parameters, Parameters.Reply_Cap);
      Rose.System_Calls.Send_Integer_64 (Parameters, Low);
      Rose.System_Calls.Send_Integer_64 (Parameters, High);
   end Handle_Bounds;

   ------------------
   -- Handle_Clamp --
   ------------------

   procedure Handle_Clamp
     (Parameters : in out Rose.Invocation.Invocation_Record)
   is
      Value  : constant Standard.Interfaces.Integer_32 :=
        Rose.System_Calls.Get_Integer_32 (Parameters, 0);
      Low    : constant Standard.Interfaces.Integer_32 :=
        Rose.System_Calls.Get_Integer_32 (Parameters, 1);
      Result : constant Standard.Interfaces.Integer_32 :=
        Local_Clamp (Parameters.Identifier, Value, Low);
   begin
      Rose.System_Calls.Initialize_Reply (Parameters, Parameters.Reply_Cap);
      Rose.System_Calls.Send_Integer_32 (Parameters, Result);
   end Handle_Clamp;

   -----------------------
   -- Handle_Difference --
   -----------------------

   procedure Handle_Difference
     (Parameters : in out Rose.Invocation.Invocation_Record)
   is
      Left   : constant Standard.Interfaces.Integer_64 :=
        Rose.System_Calls.Get_Integer_64 (Parameters, 0);
      Right  : constant Standard.Interfaces.Integer_64 :=
        Rose.System_Calls.Get_Integer_64
          (Parameters,
           Rose.Invocation.Word_64_Words);
      Result : constant Standard.Interfaces.Integer_64 :=
        Local_Difference (Parameters.Identifier, Left, Right);
   begin
      Rose.System_Calls.Initialize_Reply (Parameters, Parameters.Reply_Cap);
      Rose.System_Calls.Send_Integer_64 (Parameters, Result);
   end Handle_Difference;

   ---------------------------------
   -- Handle_Get_Signed_Interface --
   ---------------------------------

   procedure Handle_Get_Signed_Interface
     (Parameters : in out Rose.Invocation.Invocation_Record)
   is
   begin
      Rose.System_Calls.Initialize_Reply (Parameters, Parameters.Reply_Cap);
      Rose.System_Calls.Send_Error
        (Parameters,
         Rose.Invocation.Invalid_Operation);
   end Handle_Get_Signed_Interface;

   -------------------
   -- Handle_Offset --
   -------------------

   procedure Handle_Offset
     (Parameters : in out Rose.Invocation.Invocation_Record)
   is
      Delta_X : Standard.Interfaces.Integer_32 :=
        Rose.System_Calls.Get_Integer_32 (Parameters, 0);
   begin
      Local_Offset (Parameters.Identifier, Delta_X);
      Rose.System_Calls.Initialize_Reply (Parameters, Parameters.Reply_Cap);
      Rose.System_Calls.Send_Integer_32 (Parameters, Delta_X);
   end Handle_Offset;

   ---------------------
   -- Handle_Position --
   ---------------------

   procedure Handle_Position
     (Parameters : in out Rose.Invocation.Invocation_Record)
   is
      Index : constant Rose.Words.Word :=
        Rose.System_Calls.Get_Word (Parameters, 0);
      X     : Standard.Interfaces.Integer_32;
      Y     : Standard.Interfaces.Integer_32;
      Count : Natural;
   begin
      Local_Position (Parameters.Identifier, Index, X, Y, Count);
      Rose.System_Calls.Initialize_Reply (Parameters, Parameters.Reply_Cap);
      Rose.System_Calls.Send_Integer_32 (Parameters, X);
      Rose.System_Calls.Send_Integer_32 (Parameters, Y);
      Rose.System_Calls.Send_Word (Parameters, Count);
   end Handle_Position;

   -----------------------
   -- Publish_Interface --
   -----------------------

   procedure Publish_Interface
     (Server_Context : in out Rose.Server.Server_Context;
      Clamp          : Clamp_Handler;
      Position       : Position_Handler;
      Offset         : Offset_Handler;
      Difference     : Difference_Handler;
      Bounds         : Bounds_Handler)
   is
   begin
      Local_Clamp := Clamp;
      Local_Position := Position;
      Local_Offset := Offset;
      Local_Difference := Difference;
      Local_Bounds := Bounds;
      Clamp_Cap := Rose.Server.Create_Endpoint (Clamp_Endpoint);
      Position_Cap := Rose.Server.Create_Endpoint (Position_Endpoint);
      Offset_Cap := Rose.Server.Create_Endpoint (Offset_Endpoint);
      Difference_Cap := Rose.Server.Create_Endpoint (Difference_Endpoint);
      Bounds_Cap := Rose.Server.Create_Endpoint (Bounds_Endpoint);
      Published_Cap := Rose.Server.Create_Endpoint (Signed_Interface);
      Rose.Server.Register_Handler
        (Server_Context,
         Signed_Interface,
         Handle_Get_Signed_Interface'Access,
         Owns_Identifier'Access);
      Rose.Server.Register_Handler
        (Server_Context,
         Clamp_Endpoint,
         Handle_Clamp'Access,
         Owns_Identifier'Access);
      Rose.Server.Register_Handler
        (Server_Context,
         Position_Endpoint,
         Handle_Position'Access,
         Owns_Identifier'Access);
      Rose.Server.Register_Handler
        (Server_Context,
         Offset_Endpoint,
         Handle_Offset'Access,
         Owns_Identifier'Access);
      Rose.Server.Register_Handler
        (Server_Context,
         Difference_Endpoint,
         Handle_Difference'Access,
         Owns_Identifier'Access);
      Rose.Server.Register_Handler
        (Server_Context,
         Bounds_Endpoint,
         Handle_Bounds'Access,
         Owns_Identifier'Access);
      Rose.Server.Publish_Interface (Published_Cap);
   end Publish_Interface;

   ---------------------
   -- Remove_Instance --
   ---------------------

   procedure Remove_Instance
     (Identifier : Rose.Objects.Capability_Identifier)
   is
   begin
      Rose.Server.Remove_Instance (Server_Instance, Identifier);
   end Remove_Instance;

   --------------
   -- Set_Owns --
   --------------

   procedure Set_Owns (Owns : Owns_Function) is
   begin
      Local_Owns := Owns;
   end Set_Owns;

end Rose.Interfaces.Signed.Server;
