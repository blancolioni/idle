with Rose.Interfaces.Objects;
with Rose.Invocation;
with Rose.System_Calls;
with Rose.System_Calls.Reasons;

package body Rose.Interfaces.Items.Client is

   use type Rose.Invocation.Invocation_Error;

   procedure Load (Item : in out Items_Client);

   -----------
   -- Close --
   -----------

   procedure Close (Client : in out Items_Client) is
   begin
      if Client.Is_Open then
         Rose.System_Calls.Delete_Cap (Client.Pair);
         Rose.System_Calls.Delete_Cap (Client.Store);
         Rose.System_Calls.Delete_Cap (Client.Single);
      end if;
      Client.Is_Open := False;
      Rose.System_Calls.Delete_Cap (Client.Interface_Cap);
   end Close;

   --------------
   -- From_Cap --
   --------------

   function From_Cap
     (Cap : Rose.Capabilities.Capability)
      return Items_Client
   is (Items_Client'(Interface_Cap => Cap, others => <>));

   -----------------------
   -- Get_Interface_Cap --
   -----------------------

   function Get_Interface_Cap
     (Item : Items_Client)
      return Rose.Capabilities.Capability
   is (Item.Interface_Cap);

   ------------------
   -- Get_Pair_Cap --
   ------------------

   function Get_Pair_Cap
     (Item : in out Items_Client)
      return Rose.Capabilities.Capability
   is
   begin
      if not Item.Is_Open then
         Load (Item);
      end if;
      return Item.Pair;
   end Get_Pair_Cap;

   --------------------
   -- Get_Single_Cap --
   --------------------

   function Get_Single_Cap
     (Item : in out Items_Client)
      return Rose.Capabilities.Capability
   is
   begin
      if not Item.Is_Open then
         Load (Item);
      end if;
      return Item.Single;
   end Get_Single_Cap;

   -------------------
   -- Get_Store_Cap --
   -------------------

   function Get_Store_Cap
     (Item : in out Items_Client)
      return Rose.Capabilities.Capability
   is
   begin
      if not Item.Is_Open then
         Load (Item);
      end if;
      return Item.Store;
   end Get_Store_Cap;

   ------------------------
   -- Has_Pair_Operation --
   ------------------------

   function Has_Pair_Operation (Item : in out Items_Client) return Boolean is
   begin
      if not Item.Is_Open then
         Load (Item);
      end if;
      return Rose.Capabilities."/="
        (Item.Pair,
         Rose.Capabilities.Null_Capability);
   end Has_Pair_Operation;

   --------------------------
   -- Has_Single_Operation --
   --------------------------

   function Has_Single_Operation (Item : in out Items_Client) return Boolean is
   begin
      if not Item.Is_Open then
         Load (Item);
      end if;
      return Rose.Capabilities."/="
        (Item.Single,
         Rose.Capabilities.Null_Capability);
   end Has_Single_Operation;

   -------------------------
   -- Has_Store_Operation --
   -------------------------

   function Has_Store_Operation (Item : in out Items_Client) return Boolean is
   begin
      if not Item.Is_Open then
         Load (Item);
      end if;
      return Rose.Capabilities."/="
        (Item.Store,
         Rose.Capabilities.Null_Capability);
   end Has_Store_Operation;

   ---------------
   -- Items_Cap --
   ---------------

   overriding function Items_Cap
     (Item : in out Items_Client)
      return Rose.Capabilities.Capability
   is (Item.Interface_Cap);

   ----------
   -- Load --
   ----------

   procedure Load (Item : in out Items_Client) is
      Params     : aliased Rose.Invocation.Invocation_Record;
      Caps       : Rose.Capabilities.Capability_Array (1 .. Subprogram_Count);
      Index      : Natural := 0;
      First      : Natural := Natural'Last;
      Bind_Ids   : constant Rose.System_Calls.Endpoint_Id_Array :=
        (Pair_Endpoint,
         Store_Endpoint,
         Single_Endpoint);
      Bind_Error : Rose.Invocation.Invocation_Error;
   begin
      Rose.System_Calls.Bind
        (Item.Interface_Cap,
         Bind_Ids (1 .. 3),
         Caps (1 .. 3),
         Bind_Error);
      if Bind_Error /= Rose.Invocation.OK
        and then Bind_Error /= Rose.Invocation.Invalid_Operation
      then
         raise Rose.Interfaces.Objects.Invocation_Error with "Items.Open";
      end if;
      if Bind_Error = Rose.Invocation.Invalid_Operation then
         for Cap of Caps loop
            if First > Index
              or else Index - First >= Rose.Invocation.Max_Capabilities
            then
               First := Index;
               Rose.System_Calls.Initialize_Send (Params, Item.Interface_Cap);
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
               if Params.Control.Flags (Rose.Invocation.Error)
                 and then Params.Control.Error = Rose.Invocation.Interrupted
               then
                  raise Rose.Interfaces.Objects.Interrupted with "Items.Open";
               end if;
               if Params.Control.Flags (Rose.Invocation.Error) then
                  raise Rose.Interfaces.Objects.Invocation_Error
                    with Rose.System_Calls.Reasons.Failure_Message
                      ("Items.Open",
                       Params);
               end if;
            end if;
            Cap :=
              Rose.Invocation.Sent_Cap
                (Params,
                 Rose.Invocation.Capability_Index (Index - First));
            Index := Index + 1;
         end loop;
      end if;
      Item.Pair := Caps (Pair_Index + 1);
      Item.Store := Caps (Store_Index + 1);
      Item.Single := Caps (Single_Index + 1);
      Item.Is_Open := True;
   end Load;

   ----------
   -- Open --
   ----------

   procedure Open
     (Client        : out Items_Client;
      Interface_Cap : Rose.Capabilities.Capability)
   is
   begin
      Client.Is_Open := False;
      Client.Interface_Cap := Interface_Cap;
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

   overriding function Pair
     (Item     : in out Items_Client;
      Name     : String;
      Password : String)
      return Rose.Capabilities.Capability
   is
      Params : aliased Rose.Invocation.Invocation_Record;
      use type Rose.Capabilities.Capability;
   begin
      if not Item.Is_Open then
         Load (Item);
      end if;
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
      if Params.Control.Flags (Rose.Invocation.Error)
        and then Params.Control.Error = Rose.Invocation.Interrupted
      then
         raise Rose.Interfaces.Objects.Interrupted with "Items.Pair";
      end if;
      if Params.Control.Flags (Rose.Invocation.Error) then
         raise Rose.Interfaces.Objects.Invocation_Error
           with Rose.System_Calls.Reasons.Failure_Message
             ("Items.Pair",
              Params);
      end if;
      return Rose.Invocation.Sent_Cap (Params, 0);
   end Pair;

   ------------
   -- Single --
   ------------

   overriding procedure Single (Item : in out Items_Client; Name : String) is
      Params : aliased Rose.Invocation.Invocation_Record;
      use type Rose.Capabilities.Capability;
   begin
      if not Item.Is_Open then
         Load (Item);
      end if;
      Rose.System_Calls.Initialize_Send (Params, Item.Single);
      Rose.System_Calls.Send_Text (Params, Name);
      if Item.Single = Rose.Capabilities.Null_Capability then
         Params.Control.Flags (Rose.Invocation.Error) := True;
         Params.Control.Error := Rose.Invocation.Invalid_Operation;
      else
         Rose.System_Calls.Invoke_Capability (Params);
      end if;
      if Params.Control.Flags (Rose.Invocation.Error)
        and then Params.Control.Error = Rose.Invocation.Interrupted
      then
         raise Rose.Interfaces.Objects.Interrupted with "Items.Single";
      end if;
      if Params.Control.Flags (Rose.Invocation.Error) then
         raise Rose.Interfaces.Objects.Invocation_Error
           with Rose.System_Calls.Reasons.Failure_Message
             ("Items.Single",
              Params);
      end if;
   end Single;

   -----------
   -- Store --
   -----------

   overriding procedure Store
     (Item  : in out Items_Client;
      Index : Rose.Words.Word;
      Key   : String;
      Data  : System.Storage_Elements.Storage_Array;
      Owner : Rose.Capabilities.Capability)
   is
      Params : aliased Rose.Invocation.Invocation_Record;
      use type Rose.Capabilities.Capability;
   begin
      if not Item.Is_Open then
         Load (Item);
      end if;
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
      if Params.Control.Flags (Rose.Invocation.Error)
        and then Params.Control.Error = Rose.Invocation.Interrupted
      then
         raise Rose.Interfaces.Objects.Interrupted with "Items.Store";
      end if;
      if Params.Control.Flags (Rose.Invocation.Error) then
         raise Rose.Interfaces.Objects.Invocation_Error
           with Rose.System_Calls.Reasons.Failure_Message
             ("Items.Store",
              Params);
      end if;
   end Store;

end Rose.Interfaces.Items.Client;
