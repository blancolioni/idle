with Rose.System_Calls;

package body Rose.Interfaces.Flags.Client is

   use type Rose.Words.Word_32;

   use type Rose.Invocation.Invocation_Error;

   Last_Error : Rose.Invocation.Invocation_Error := Rose.Invocation.OK;

   -----------
   -- Close --
   -----------

   procedure Close (Client : in out Flags_Client) is
   begin
      Client.Is_Open := False;
      Rose.System_Calls.Delete_Cap (Client.Is_Set);
      Rose.System_Calls.Delete_Cap (Client.Query);
      Rose.System_Calls.Delete_Cap (Client.Toggle);
      Rose.System_Calls.Delete_Cap (Client.Interface_Cap);
   end Close;

   -----------------------
   -- Get_Interface_Cap --
   -----------------------

   function Get_Interface_Cap
     (Item : Flags_Client)
      return Rose.Capabilities.Capability
   is (Item.Interface_Cap);

   --------------------
   -- Get_Is_Set_Cap --
   --------------------

   function Get_Is_Set_Cap
     (Item : Flags_Client)
      return Rose.Capabilities.Capability
   is (Item.Is_Set);

   --------------------
   -- Get_Last_Error --
   --------------------

   function Get_Last_Error
      return Rose.Invocation.Invocation_Error
   is (Last_Error);

   -------------------
   -- Get_Query_Cap --
   -------------------

   function Get_Query_Cap
     (Item : Flags_Client)
      return Rose.Capabilities.Capability
   is (Item.Query);

   --------------------
   -- Get_Toggle_Cap --
   --------------------

   function Get_Toggle_Cap
     (Item : Flags_Client)
      return Rose.Capabilities.Capability
   is (Item.Toggle);

   ---------------
   -- Has_Error --
   ---------------

   function Has_Error return Boolean is (Last_Error /= Rose.Invocation.OK);

   --------------------------
   -- Has_Is_Set_Operation --
   --------------------------

   function Has_Is_Set_Operation
     (Item : Flags_Client)
      return Boolean
   is (Rose.Capabilities."/="
     (Item.Is_Set,
      Rose.Capabilities.Null_Capability));

   -------------------------
   -- Has_Query_Operation --
   -------------------------

   function Has_Query_Operation
     (Item : Flags_Client)
      return Boolean
   is (Rose.Capabilities."/=" (Item.Query, Rose.Capabilities.Null_Capability));

   --------------------------
   -- Has_Toggle_Operation --
   --------------------------

   function Has_Toggle_Operation
     (Item : Flags_Client)
      return Boolean
   is (Rose.Capabilities."/="
     (Item.Toggle,
      Rose.Capabilities.Null_Capability));

   ------------
   -- Is_Set --
   ------------

   function Is_Set
     (Item    : Flags_Client;
      Name    : String;
      Default : Boolean)
      return Boolean
   is
      Params : aliased Rose.Invocation.Invocation_Record;
      use type Rose.Capabilities.Capability;
   begin
      Rose.System_Calls.Initialize_Send (Params, Item.Is_Set);
      Rose.System_Calls.Send_Text (Params, Name);
      Rose.System_Calls.Send_Word (Params, Natural (Boolean'Pos (Default)));
      Rose.System_Calls.Receive_Words (Params, 1);
      if Item.Is_Set = Rose.Capabilities.Null_Capability then
         Params.Control.Flags (Rose.Invocation.Error) := True;
         Params.Control.Error := Rose.Invocation.Invalid_Operation;
      else
         Rose.System_Calls.Invoke_Capability (Params);
      end if;
      Last_Error := Rose.Invocation.OK;
      if Params.Control.Flags (Rose.Invocation.Error) then
         Last_Error := Params.Control.Error;
      end if;
      return Rose.System_Calls.Get_Word_32 (Params, 0) /= 0;
   end Is_Set;

   ----------
   -- Open --
   ----------

   procedure Open
     (Client        : out Flags_Client;
      Interface_Cap : Rose.Capabilities.Capability)
   is
      Params     : aliased Rose.Invocation.Invocation_Record;
      Caps       : Rose.Capabilities.Capability_Array
        (1 .. Subprogram_Count) :=
        (others => Rose.Capabilities.Null_Capability);
      Index      : Natural := 0;
      First      : Natural := Natural'Last;
      Bind_Ids   : constant Rose.System_Calls.Endpoint_Id_Array :=
        (Is_Set_Endpoint,
         Query_Endpoint,
         Toggle_Endpoint);
      Bind_Error : Rose.Invocation.Invocation_Error;
   begin
      Client.Is_Open := False;
      Client.Interface_Cap := Interface_Cap;
      Last_Error := Rose.Invocation.OK;
      Rose.System_Calls.Bind
        (Interface_Cap,
         Bind_Ids (1 .. 3),
         Caps (1 .. 3),
         Bind_Error);
      if Bind_Error /= Rose.Invocation.OK
        and then Bind_Error /= Rose.Invocation.Invalid_Operation
      then
         Last_Error := Bind_Error;
      end if;
      if Bind_Error = Rose.Invocation.Invalid_Operation then
         for Cap of Caps loop
            if Last_Error = Rose.Invocation.OK
              and then (First > Index
                or else Index - First >= Rose.Invocation.Max_Capabilities)
            then
               First := Index;
               Rose.System_Calls.Initialize_Send (Params, Interface_Cap);
               Rose.System_Calls.Send_Word (Params, Natural (0));
               Rose.System_Calls.Send_Word (Params, First);
               Rose.System_Calls.Send_Word
                 (Params,
                  Natural'Min
                    (Rose.Invocation.Max_Capabilities,
                     Subprogram_Count - First));
               Rose.System_Calls.Receive_Caps
                 (Params,
                  Natural'Min
                    (Rose.Invocation.Max_Capabilities,
                     Subprogram_Count - First));
               Rose.System_Calls.Invoke_Capability (Params);
               if Params.Control.Flags (Rose.Invocation.Error) then
                  Last_Error := Params.Control.Error;
               end if;
            end if;
            if Last_Error = Rose.Invocation.OK then
               Cap :=
                 Rose.Invocation.Sent_Cap
                   (Params,
                    Rose.Invocation.Capability_Index (Index - First));
            end if;
            Index := Index + 1;
         end loop;
      end if;
      Client.Is_Set := Caps (Is_Set_Index + 1);
      Client.Query := Caps (Query_Index + 1);
      Client.Toggle := Caps (Toggle_Index + 1);
      Client.Is_Open := Last_Error = Rose.Invocation.OK;
   end Open;

   ------------------
   -- Open_Cap_Set --
   ------------------

   procedure Open_Cap_Set
     (Client : out Flags_Client;
      Is_Set : Rose.Capabilities.Capability;
      Query  : Rose.Capabilities.Capability;
      Toggle : Rose.Capabilities.Capability)
   is
   begin
      Client.Interface_Cap := Rose.Capabilities.Null_Capability;
      Client.Is_Set := Is_Set;
      Client.Query := Query;
      Client.Toggle := Toggle;
      Client.Is_Open := True;
   end Open_Cap_Set;

   -----------
   -- Query --
   -----------

   procedure Query
     (Item    : Flags_Client;
      Index   : Rose.Words.Word;
      Trusted : out Boolean;
      Count   : out Natural)
   is
      Params : aliased Rose.Invocation.Invocation_Record;
      use type Rose.Capabilities.Capability;
   begin
      Rose.System_Calls.Initialize_Send (Params, Item.Query);
      Rose.System_Calls.Send_Word (Params, Index);
      Rose.System_Calls.Receive_Words (Params, 2);
      if Item.Query = Rose.Capabilities.Null_Capability then
         Params.Control.Flags (Rose.Invocation.Error) := True;
         Params.Control.Error := Rose.Invocation.Invalid_Operation;
      else
         Rose.System_Calls.Invoke_Capability (Params);
      end if;
      Last_Error := Rose.Invocation.OK;
      if Params.Control.Flags (Rose.Invocation.Error) then
         Last_Error := Params.Control.Error;
      end if;
      Trusted := Rose.System_Calls.Get_Word_32 (Params, 0) /= 0;
      Count := Natural (Rose.System_Calls.Get_Word (Params, 1));
   end Query;

   ------------
   -- Toggle --
   ------------

   procedure Toggle (Item : Flags_Client; Value : in out Boolean) is
      Params : aliased Rose.Invocation.Invocation_Record;
      use type Rose.Capabilities.Capability;
   begin
      Rose.System_Calls.Initialize_Send (Params, Item.Toggle);
      Rose.System_Calls.Send_Word (Params, Natural (Boolean'Pos (Value)));
      Rose.System_Calls.Receive_Words (Params, 1);
      if Item.Toggle = Rose.Capabilities.Null_Capability then
         Params.Control.Flags (Rose.Invocation.Error) := True;
         Params.Control.Error := Rose.Invocation.Invalid_Operation;
      else
         Rose.System_Calls.Invoke_Capability (Params);
      end if;
      Last_Error := Rose.Invocation.OK;
      if Params.Control.Flags (Rose.Invocation.Error) then
         Last_Error := Params.Control.Error;
      end if;
      Value := Rose.System_Calls.Get_Word_32 (Params, 0) /= 0;
   end Toggle;

end Rose.Interfaces.Flags.Client;
