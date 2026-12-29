with Rose.Interfaces.Objects;
with Rose.Invocation;
with Rose.System_Calls;
with Rose.System_Calls.Reasons;

package body Rose.Interfaces.Long_Descendant_Interface_Name.Client is

   use type Rose.Invocation.Invocation_Error;

   procedure Load (Item : in out Long_Descendant_Interface_Name_Client);

   -----------
   -- Close --
   -----------

   procedure Close (Client : in out Long_Descendant_Interface_Name_Client) is
      use type Rose.Capabilities.Capability;
   begin
      if Client.Is_Open then
         Rose.System_Calls.Delete_Cap (Client.Reset);
         Rose.System_Calls.Delete_Cap (Client.Value);
      end if;
      Client.Is_Open := False;
      if Client.Long_Ancestor_Interface_Name_Interface_Cap /= Rose.Capabilities
        .Null_Capability
      then
         Rose.System_Calls.Delete_Cap
           (Client.Long_Ancestor_Interface_Name_Interface_Cap);
         Client.Long_Ancestor_Interface_Name_Interface_Cap :=
           Rose.Capabilities.Null_Capability;
      end if;
      Rose.System_Calls.Delete_Cap (Client.Interface_Cap);
   end Close;

   --------------
   -- From_Cap --
   --------------

   function From_Cap
     (Cap : Rose.Capabilities.Capability)
      return Long_Descendant_Interface_Name_Client
   is (Long_Descendant_Interface_Name_Client'
         (Interface_Cap => Cap, others => <>));

   -----------------------
   -- Get_Interface_Cap --
   -----------------------

   function Get_Interface_Cap
     (Item : Long_Descendant_Interface_Name_Client)
      return Rose.Capabilities.Capability
   is (Item.Interface_Cap);

   -------------------
   -- Get_Reset_Cap --
   -------------------

   function Get_Reset_Cap
     (Item : in out Long_Descendant_Interface_Name_Client)
      return Rose.Capabilities.Capability
   is
   begin
      if not Item.Is_Open then
         Load (Item);
      end if;
      return Item.Reset;
   end Get_Reset_Cap;

   -------------------
   -- Get_Value_Cap --
   -------------------

   function Get_Value_Cap
     (Item : in out Long_Descendant_Interface_Name_Client)
      return Rose.Capabilities.Capability
   is
   begin
      if not Item.Is_Open then
         Load (Item);
      end if;
      return Item.Value;
   end Get_Value_Cap;

   -------------------------
   -- Has_Reset_Operation --
   -------------------------

   function Has_Reset_Operation
     (Item : in out Long_Descendant_Interface_Name_Client)
      return Boolean
   is
   begin
      if not Item.Is_Open then
         Load (Item);
      end if;
      return Rose.Capabilities."/="
        (Item.Reset,
         Rose.Capabilities.Null_Capability);
   end Has_Reset_Operation;

   -------------------------
   -- Has_Value_Operation --
   -------------------------

   function Has_Value_Operation
     (Item : in out Long_Descendant_Interface_Name_Client)
      return Boolean
   is
   begin
      if not Item.Is_Open then
         Load (Item);
      end if;
      return Rose.Capabilities."/="
        (Item.Value,
         Rose.Capabilities.Null_Capability);
   end Has_Value_Operation;

   ----------
   -- Load --
   ----------

   procedure Load (Item : in out Long_Descendant_Interface_Name_Client) is
      Caps       : Rose.Capabilities.Capability_Array
        (1 .. Subprogram_Count) :=
        (others => Rose.Capabilities.Null_Capability);
      Bind_Ids   : constant Rose.System_Calls.Endpoint_Id_Array :=
        (Reset_Endpoint,
         Value_Endpoint);
      Bind_Error : Rose.Invocation.Invocation_Error;
   begin
      Rose.System_Calls.Bind
        (Item.Interface_Cap,
         Bind_Ids (1 .. 2),
         Caps (1 .. 2),
         Bind_Error);
      if Bind_Error /= Rose.Invocation.OK then
         raise Rose.Interfaces.Objects.Invocation_Error
           with "Long_Descendant_Interface_Name.Open";
      end if;
      Item.Reset := Caps (Reset_Index + 1);
      Item.Value := Caps (Value_Index + 1);
      Item.Is_Open := True;
   end Load;

   --------------------------------------
   -- Long_Ancestor_Interface_Name_Cap --
   --------------------------------------

   overriding function Long_Ancestor_Interface_Name_Cap
     (Item : in out Long_Descendant_Interface_Name_Client)
      return Rose.Capabilities.Capability
   is
      use type Rose.Capabilities.Capability;
      Params : aliased Rose.Invocation.Invocation_Record;
   begin
      if Item.Long_Ancestor_Interface_Name_Interface_Cap = Rose.Capabilities
        .Null_Capability
        and then Item.Interface_Cap /= Rose.Capabilities.Null_Capability
      then
         Rose.System_Calls.Initialize_Send (Params, Item.Interface_Cap);
         Rose.System_Calls.Send_Endpoint
           (Params,
            Long_Ancestor_Interface_Name_Interface);
         Rose.System_Calls.Receive_Caps (Params, 1);
         Rose.System_Calls.Invoke_Capability (Params);
         if Params.Control.Flags (Rose.Invocation.Error)
           and then Params.Control.Error = Rose.Invocation.Interrupted
         then
            raise Rose.Interfaces.Objects.Interrupted
              with "Long_Descendant_Interface_Name."
                & "Long_Ancestor_Interface_Name_Cap";
         end if;
         if Params.Control.Flags (Rose.Invocation.Error) then
            raise Rose.Interfaces.Objects.Invocation_Error
              with Rose.System_Calls.Reasons.Failure_Message
                ("Long_Descendant_Interface_Name."
                   & "Long_Ancestor_Interface_Name_Cap",
                 Params);
         end if;
         Item.Long_Ancestor_Interface_Name_Interface_Cap :=
           Rose.Invocation.Sent_Cap (Params, 0);
      end if;
      return Item.Long_Ancestor_Interface_Name_Interface_Cap;
   end Long_Ancestor_Interface_Name_Cap;

   ----------------------------------------
   -- Long_Descendant_Interface_Name_Cap --
   ----------------------------------------

   overriding function Long_Descendant_Interface_Name_Cap
     (Item : in out Long_Descendant_Interface_Name_Client)
      return Rose.Capabilities.Capability
   is (Item.Interface_Cap);

   ----------
   -- Open --
   ----------

   procedure Open
     (Client        : out Long_Descendant_Interface_Name_Client;
      Interface_Cap : Rose.Capabilities.Capability)
   is
   begin
      Client.Is_Open := False;
      Client.Interface_Cap := Interface_Cap;
      Client.Long_Ancestor_Interface_Name_Interface_Cap :=
        Rose.Capabilities.Null_Capability;
   end Open;

   ------------------
   -- Open_Cap_Set --
   ------------------

   procedure Open_Cap_Set
     (Client : out Long_Descendant_Interface_Name_Client;
      Reset  : Rose.Capabilities.Capability;
      Value  : Rose.Capabilities.Capability)
   is
   begin
      Client.Interface_Cap := Rose.Capabilities.Null_Capability;
      Client.Reset := Reset;
      Client.Value := Value;
      Client.Is_Open := True;
   end Open_Cap_Set;

   -----------
   -- Reset --
   -----------

   overriding procedure Reset
     (Item : in out Long_Descendant_Interface_Name_Client)
   is
      Params : aliased Rose.Invocation.Invocation_Record;
      use type Rose.Capabilities.Capability;
   begin
      if not Item.Is_Open then
         Load (Item);
      end if;
      Rose.System_Calls.Initialize_Send (Params, Item.Reset);
      if Item.Reset = Rose.Capabilities.Null_Capability then
         Params.Control.Flags (Rose.Invocation.Error) := True;
         Params.Control.Error := Rose.Invocation.Invalid_Operation;
      else
         Rose.System_Calls.Invoke_Capability (Params);
      end if;
      if Params.Control.Flags (Rose.Invocation.Error)
        and then Params.Control.Error = Rose.Invocation.Interrupted
      then
         raise Rose.Interfaces.Objects.Interrupted
           with "Long_Descendant_Interface_Name.Reset";
      end if;
      if Params.Control.Flags (Rose.Invocation.Error) then
         raise Rose.Interfaces.Objects.Invocation_Error
           with Rose.System_Calls.Reasons.Failure_Message
             ("Long_Descendant_Interface_Name.Reset",
              Params);
      end if;
   end Reset;

   -----------
   -- Value --
   -----------

   overriding function Value
     (Item : in out Long_Descendant_Interface_Name_Client)
      return Rose.Words.Word
   is
      Params : aliased Rose.Invocation.Invocation_Record;
      use type Rose.Capabilities.Capability;
   begin
      if not Item.Is_Open then
         Load (Item);
      end if;
      Rose.System_Calls.Initialize_Send (Params, Item.Value);
      Rose.System_Calls.Receive_Words (Params, 1);
      if Item.Value = Rose.Capabilities.Null_Capability then
         Params.Control.Flags (Rose.Invocation.Error) := True;
         Params.Control.Error := Rose.Invocation.Invalid_Operation;
      else
         Rose.System_Calls.Invoke_Capability (Params);
      end if;
      if Params.Control.Flags (Rose.Invocation.Error)
        and then Params.Control.Error = Rose.Invocation.Interrupted
      then
         raise Rose.Interfaces.Objects.Interrupted
           with "Long_Descendant_Interface_Name.Value";
      end if;
      if Params.Control.Flags (Rose.Invocation.Error) then
         raise Rose.Interfaces.Objects.Invocation_Error
           with Rose.System_Calls.Reasons.Failure_Message
             ("Long_Descendant_Interface_Name.Value",
              Params);
      end if;
      return Rose.System_Calls.Get_Word (Params, 0);
   end Value;

end Rose.Interfaces.Long_Descendant_Interface_Name.Client;
