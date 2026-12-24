with Rose.System_Calls;

package body Rose.Interfaces.Cap_Set.Client is

   use type Rose.Invocation.Invocation_Error;

   Last_Error : Rose.Invocation.Invocation_Error := Rose.Invocation.OK;

   ------------
   -- Append --
   ------------

   procedure Append
     (Item : Cap_Set_Client;
      Cap  : Rose.Capabilities.Capability)
   is
      Params : aliased Rose.Invocation.Invocation_Record;
      use type Rose.Capabilities.Capability;
   begin
      Rose.System_Calls.Initialize_Send (Params, Item.Append);
      Rose.System_Calls.Send_Cap (Params, Cap);
      if Item.Append = Rose.Capabilities.Null_Capability then
         Params.Control.Flags (Rose.Invocation.Error) := True;
         Params.Control.Error := Rose.Invocation.Invalid_Operation;
      else
         Rose.System_Calls.Invoke_Capability (Params);
      end if;
      Last_Error := Rose.Invocation.OK;
      if Params.Control.Flags (Rose.Invocation.Error) then
         Last_Error := Params.Control.Error;
      end if;
   end Append;

   -----------
   -- Close --
   -----------

   procedure Close (Client : in out Cap_Set_Client) is
   begin
      Client.Is_Open := False;
      Rose.System_Calls.Delete_Cap (Client.Append);
      Rose.System_Calls.Delete_Cap (Client.Get_Cap);
      Rose.System_Calls.Delete_Cap (Client.Length);
      Rose.System_Calls.Delete_Cap (Client.Interface_Cap);
   end Close;

   --------------------
   -- Get_Append_Cap --
   --------------------

   function Get_Append_Cap
     (Item : Cap_Set_Client)
      return Rose.Capabilities.Capability
   is (Item.Append);

   -------------
   -- Get_Cap --
   -------------

   function Get_Cap
     (Item  : Cap_Set_Client;
      Index : Positive)
      return Rose.Capabilities.Capability
   is
      Params : aliased Rose.Invocation.Invocation_Record;
      use type Rose.Capabilities.Capability;
   begin
      Rose.System_Calls.Initialize_Send (Params, Item.Get_Cap);
      Rose.System_Calls.Send_Word (Params, Index);
      Rose.System_Calls.Receive_Caps (Params, 1);
      if Item.Get_Cap = Rose.Capabilities.Null_Capability then
         Params.Control.Flags (Rose.Invocation.Error) := True;
         Params.Control.Error := Rose.Invocation.Invalid_Operation;
      else
         Rose.System_Calls.Invoke_Capability (Params);
      end if;
      Last_Error := Rose.Invocation.OK;
      if Params.Control.Flags (Rose.Invocation.Error) then
         Last_Error := Params.Control.Error;
      end if;
      return Rose.Invocation.Sent_Cap (Params, 0);
   end Get_Cap;

   ---------------------
   -- Get_Get_Cap_Cap --
   ---------------------

   function Get_Get_Cap_Cap
     (Item : Cap_Set_Client)
      return Rose.Capabilities.Capability
   is (Item.Get_Cap);

   -----------------------
   -- Get_Interface_Cap --
   -----------------------

   function Get_Interface_Cap
     (Item : Cap_Set_Client)
      return Rose.Capabilities.Capability
   is (Item.Interface_Cap);

   --------------------
   -- Get_Last_Error --
   --------------------

   function Get_Last_Error
      return Rose.Invocation.Invocation_Error
   is (Last_Error);

   --------------------
   -- Get_Length_Cap --
   --------------------

   function Get_Length_Cap
     (Item : Cap_Set_Client)
      return Rose.Capabilities.Capability
   is (Item.Length);

   --------------------------
   -- Has_Append_Operation --
   --------------------------

   function Has_Append_Operation
     (Item : Cap_Set_Client)
      return Boolean
   is (Rose.Capabilities."/="
     (Item.Append,
      Rose.Capabilities.Null_Capability));

   ---------------
   -- Has_Error --
   ---------------

   function Has_Error return Boolean is (Last_Error /= Rose.Invocation.OK);

   ---------------------------
   -- Has_Get_Cap_Operation --
   ---------------------------

   function Has_Get_Cap_Operation
     (Item : Cap_Set_Client)
      return Boolean
   is (Rose.Capabilities."/="
     (Item.Get_Cap,
      Rose.Capabilities.Null_Capability));

   --------------------------
   -- Has_Length_Operation --
   --------------------------

   function Has_Length_Operation
     (Item : Cap_Set_Client)
      return Boolean
   is (Rose.Capabilities."/="
     (Item.Length,
      Rose.Capabilities.Null_Capability));

   ------------
   -- Length --
   ------------

   function Length (Item : Cap_Set_Client) return Natural is
      Params : aliased Rose.Invocation.Invocation_Record;
      use type Rose.Capabilities.Capability;
   begin
      Rose.System_Calls.Initialize_Send (Params, Item.Length);
      Rose.System_Calls.Receive_Words (Params, 1);
      if Item.Length = Rose.Capabilities.Null_Capability then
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
   end Length;

   ----------
   -- Open --
   ----------

   procedure Open
     (Client        : out Cap_Set_Client;
      Interface_Cap : Rose.Capabilities.Capability)
   is
      Params     : aliased Rose.Invocation.Invocation_Record;
      Caps       : Rose.Capabilities.Capability_Array
        (1 .. Subprogram_Count) :=
        (others => Rose.Capabilities.Null_Capability);
      Index      : Natural := 0;
      First      : Natural := Natural'Last;
      Bind_Ids   : constant Rose.System_Calls.Endpoint_Id_Array :=
        (Append_Endpoint,
         Get_Cap_Endpoint,
         Length_Endpoint);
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
      Client.Append := Caps (Append_Index + 1);
      Client.Get_Cap := Caps (Get_Cap_Index + 1);
      Client.Length := Caps (Length_Index + 1);
      Client.Is_Open := Last_Error = Rose.Invocation.OK;
   end Open;

   ------------------
   -- Open_Cap_Set --
   ------------------

   procedure Open_Cap_Set
     (Client  : out Cap_Set_Client;
      Append  : Rose.Capabilities.Capability;
      Get_Cap : Rose.Capabilities.Capability;
      Length  : Rose.Capabilities.Capability)
   is
   begin
      Client.Interface_Cap := Rose.Capabilities.Null_Capability;
      Client.Append := Append;
      Client.Get_Cap := Get_Cap;
      Client.Length := Length;
      Client.Is_Open := True;
   end Open_Cap_Set;

end Rose.Interfaces.Cap_Set.Client;
