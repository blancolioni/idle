with Rose.System_Calls;

package body Rose.Interfaces.Files.Directory.Client is

   use type Rose.Invocation.Invocation_Error;

   Last_Error : Rose.Invocation.Invocation_Error := Rose.Invocation.OK;

   -----------
   -- Close --
   -----------

   procedure Close (Client : in out Directory_Client) is
   begin
      Client.Is_Open := False;
      Rose.System_Calls.Delete_Cap (Client.Entry_Count);
      Rose.System_Calls.Delete_Cap (Client.Interface_Cap);
   end Close;

   -----------------
   -- Entry_Count --
   -----------------

   function Entry_Count (Item : Directory_Client) return Natural is
      Params : aliased Rose.Invocation.Invocation_Record;
      use type Rose.Capabilities.Capability;
   begin
      Rose.System_Calls.Initialize_Send (Params, Item.Entry_Count);
      Rose.System_Calls.Receive_Words (Params, 1);
      if Item.Entry_Count = Rose.Capabilities.Null_Capability then
         Params.Control.Flags (Rose.Invocation.Error) := True;
         Params.Control.Error := Rose.Invocation.Invalid_Operation;
      else
         Rose.System_Calls.Invoke_Capability (Params);
      end if;
      Last_Error := Rose.Invocation.OK;
      if Params.Control.Flags (Rose.Invocation.Error) then
         Last_Error := Params.Control.Error;
      end if;
      return Natural (Rose.System_Calls.Get_Word (Params, 0));
   end Entry_Count;

   -------------------------
   -- Get_Entry_Count_Cap --
   -------------------------

   function Get_Entry_Count_Cap
     (Item : Directory_Client)
      return Rose.Capabilities.Capability
   is (Item.Entry_Count);

   -----------------------
   -- Get_Interface_Cap --
   -----------------------

   function Get_Interface_Cap
     (Item : Directory_Client)
      return Rose.Capabilities.Capability
   is (Item.Interface_Cap);

   --------------------
   -- Get_Last_Error --
   --------------------

   function Get_Last_Error
      return Rose.Invocation.Invocation_Error
   is (Last_Error);

   -------------------------------
   -- Has_Entry_Count_Operation --
   -------------------------------

   function Has_Entry_Count_Operation
     (Item : Directory_Client)
      return Boolean
   is (Rose.Capabilities."/="
     (Item.Entry_Count,
      Rose.Capabilities.Null_Capability));

   ---------------
   -- Has_Error --
   ---------------

   function Has_Error return Boolean is (Last_Error /= Rose.Invocation.OK);

   ----------
   -- Open --
   ----------

   procedure Open
     (Client        : out Directory_Client;
      Interface_Cap : Rose.Capabilities.Capability)
   is
      Caps       : Rose.Capabilities.Capability_Array
        (1 .. Subprogram_Count) :=
        (others => Rose.Capabilities.Null_Capability);
      Bind_Ids   : constant Rose.System_Calls.Endpoint_Id_Array :=
        (1 => Entry_Count_Endpoint);
      Bind_Error : Rose.Invocation.Invocation_Error;
   begin
      Client.Is_Open := False;
      Client.Interface_Cap := Interface_Cap;
      Last_Error := Rose.Invocation.OK;
      Rose.System_Calls.Bind
        (Interface_Cap,
         Bind_Ids (1 .. 1),
         Caps (1 .. 1),
         Bind_Error);
      if Bind_Error /= Rose.Invocation.OK then
         Last_Error := Bind_Error;
      end if;
      Client.Entry_Count := Caps (Entry_Count_Index + 1);
      Client.Is_Open := Last_Error = Rose.Invocation.OK;
   end Open;

   ------------------
   -- Open_Cap_Set --
   ------------------

   procedure Open_Cap_Set
     (Client      : out Directory_Client;
      Entry_Count : Rose.Capabilities.Capability)
   is
   begin
      Client.Interface_Cap := Rose.Capabilities.Null_Capability;
      Client.Entry_Count := Entry_Count;
      Client.Is_Open := True;
   end Open_Cap_Set;

end Rose.Interfaces.Files.Directory.Client;
