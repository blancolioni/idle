with Rose.System_Calls;

package body Rose.Interfaces.Items.Client is

   use type Rose.Invocation.Invocation_Error;

   Last_Error : Rose.Invocation.Invocation_Error := Rose.Invocation.OK;

   -----------
   -- Close --
   -----------

   procedure Close (Client : in out Items_Client) is
   begin
      Client.Is_Open := False;
      Rose.System_Calls.Delete_Cap (Client.Pair);
      Rose.System_Calls.Delete_Cap (Client.Store);
      Rose.System_Calls.Delete_Cap (Client.Single);
      Rose.System_Calls.Delete_Cap (Client.Interface_Cap);
   end Close;

   -----------------------
   -- Get_Interface_Cap --
   -----------------------

   function Get_Interface_Cap
     (Item : Items_Client)
      return Rose.Capabilities.Capability
   is (Item.Interface_Cap);

   --------------------
   -- Get_Last_Error --
   --------------------

   function Get_Last_Error
      return Rose.Invocation.Invocation_Error
   is (Last_Error);

   ------------------
   -- Get_Pair_Cap --
   ------------------

   function Get_Pair_Cap
     (Item : Items_Client)
      return Rose.Capabilities.Capability
   is (Item.Pair);

   --------------------
   -- Get_Single_Cap --
   --------------------

   function Get_Single_Cap
     (Item : Items_Client)
      return Rose.Capabilities.Capability
   is (Item.Single);

   -------------------
   -- Get_Store_Cap --
   -------------------

   function Get_Store_Cap
     (Item : Items_Client)
      return Rose.Capabilities.Capability
   is (Item.Store);

   ---------------
   -- Has_Error --
   ---------------

   function Has_Error return Boolean is (Last_Error /= Rose.Invocation.OK);

   ------------------------
   -- Has_Pair_Operation --
   ------------------------

   function Has_Pair_Operation
     (Item : Items_Client)
      return Boolean
   is (Rose.Capabilities."/=" (Item.Pair, Rose.Capabilities.Null_Capability));

   --------------------------
   -- Has_Single_Operation --
   --------------------------

   function Has_Single_Operation
     (Item : Items_Client)
      return Boolean
   is (Rose.Capabilities."/="
     (Item.Single,
      Rose.Capabilities.Null_Capability));

   -------------------------
   -- Has_Store_Operation --
   -------------------------

   function Has_Store_Operation
     (Item : Items_Client)
      return Boolean
   is (Rose.Capabilities."/=" (Item.Store, Rose.Capabilities.Null_Capability));

   ----------
   -- Open --
   ----------

   procedure Open
     (Client        : out Items_Client;
      Interface_Cap : Rose.Capabilities.Capability)
   is
      Params     : aliased Rose.Invocation.Invocation_Record;
      Caps       : Rose.Capabilities.Capability_Array
        (1 .. Subprogram_Count) :=
        (others => Rose.Capabilities.Null_Capability);
      Index      : Natural := 0;
      First      : Natural := Natural'Last;
      Bind_Ids   : constant Rose.System_Calls.Endpoint_Id_Array :=
        (Pair_Endpoint,
         Store_Endpoint,
         Single_Endpoint);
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
      Client.Pair := Caps (Pair_Index + 1);
      Client.Store := Caps (Store_Index + 1);
      Client.Single := Caps (Single_Index + 1);
      Client.Is_Open := Last_Error = Rose.Invocation.OK;
   end Open;

   ------------------
   -- Open_Cap_Set --
   ------------------

   procedure Open_Cap_Set
     (Client : out Items_Client;
      Pair   : Rose.Capabilities.Capability;
      Store  : Rose.Capabilities.Capability;
      Single : Rose.Capabilities.Capability)
   is
   begin
      Client.Interface_Cap := Rose.Capabilities.Null_Capability;
      Client.Pair := Pair;
      Client.Store := Store;
      Client.Single := Single;
      Client.Is_Open := True;
   end Open_Cap_Set;

   ----------
   -- Pair --
   ----------

   function Pair
     (Item     : Items_Client;
      Name     : String;
      Password : String)
      return Rose.Capabilities.Capability
   is
      Params : aliased Rose.Invocation.Invocation_Record;
      use type Rose.Capabilities.Capability;
   begin
      Rose.System_Calls.Initialize_Send (Params, Item.Pair);
      Rose.System_Calls.Start_Items (Params);
      Rose.System_Calls.Send_Text_Item (Params, Name);
      Rose.System_Calls.Send_Text_Item (Params, Password);
      Rose.System_Calls.Receive_Caps (Params, 1);
      if Item.Pair = Rose.Capabilities.Null_Capability then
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
   end Pair;

   ------------
   -- Single --
   ------------

   procedure Single (Item : Items_Client; Name : String) is
      Params : aliased Rose.Invocation.Invocation_Record;
      use type Rose.Capabilities.Capability;
   begin
      Rose.System_Calls.Initialize_Send (Params, Item.Single);
      Rose.System_Calls.Send_Text (Params, Name);
      if Item.Single = Rose.Capabilities.Null_Capability then
         Params.Control.Flags (Rose.Invocation.Error) := True;
         Params.Control.Error := Rose.Invocation.Invalid_Operation;
      else
         Rose.System_Calls.Invoke_Capability (Params);
      end if;
      Last_Error := Rose.Invocation.OK;
      if Params.Control.Flags (Rose.Invocation.Error) then
         Last_Error := Params.Control.Error;
      end if;
   end Single;

   -----------
   -- Store --
   -----------

   procedure Store
     (Item  : Items_Client;
      Index : Rose.Words.Word;
      Key   : String;
      Data  : System.Storage_Elements.Storage_Array;
      Owner : Rose.Capabilities.Capability)
   is
      Params : aliased Rose.Invocation.Invocation_Record;
      use type Rose.Capabilities.Capability;
   begin
      Rose.System_Calls.Initialize_Send (Params, Item.Store);
      Rose.System_Calls.Start_Items (Params);
      Rose.System_Calls.Send_Word (Params, Index);
      Rose.System_Calls.Send_Text_Item (Params, Key);
      Rose.System_Calls.Send_Storage_Item (Params, Data);
      Rose.System_Calls.Send_Cap (Params, Owner);
      if Item.Store = Rose.Capabilities.Null_Capability then
         Params.Control.Flags (Rose.Invocation.Error) := True;
         Params.Control.Error := Rose.Invocation.Invalid_Operation;
      else
         Rose.System_Calls.Invoke_Capability (Params);
      end if;
      Last_Error := Rose.Invocation.OK;
      if Params.Control.Flags (Rose.Invocation.Error) then
         Last_Error := Params.Control.Error;
      end if;
   end Store;

end Rose.Interfaces.Items.Client;
