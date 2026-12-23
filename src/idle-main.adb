with Ada.Command_Line;
with Ada.Containers.Indefinite_Vectors;
with Ada.Strings.Unbounded;
with Ada.Text_IO;

with Idle.Check;
with Idle.Diagnostics;
with Idle.Endpoints;
with Idle.Hierarchy;
with Idle.Host_Backings;
with Idle.Member_Table;
with Idle.Parser;
with Idle.Syntax;
with Idle.Targets.Kernel;

procedure Idle.Main is

   --  idle [--syntax-only | --check | --list-endpoints | --list-fields
   --        | --list-views | --member-table]
   --       [--target TARGET]
   --       [--command-client] [--host-backings FILE]
   --       [-I DIRECTORY]... [-o DIRECTORY] FILE.idl...
   --
   --  --command-client writes only the client of each command, for a
   --  program that launches it (idle#103), and needs --target user.
   --
   --  --host-backings names the file of the host implementations of
   --  interfaces (Idle.Host_Backings), which a command built for the host
   --  target opens for its interface arguments and role members
   --  (idle#133). It needs --target host.
   --
   --  -I adds a directory to search for the declarations that a file
   --  names, after the file's own directory.
   --
   --  --check checks the files together, as the interfaces a build
   --  compiles, and generates nothing (see Idle.Check). --list-endpoints
   --  writes the endpoint id and canonical form of each interface, each
   --  subprogram it declares, and each record it declares, to standard
   --  output (see Idle.Endpoints). --list-fields writes the fields of each
   --  record, one to a line, for Rose's check that a record only gains
   --  fields with defaults within a series (idle#114, Rose ADR 0048).
   --  --list-views writes each view, one to a line, for Rose's views.txt,
   --  which the shell reads to pass a bound's view (idle#142).
   --
   --  --member-table writes Rose.Interfaces.Member_Table, the members of
   --  every interface among the files, to the output directory, and
   --  generates nothing else (see Idle.Member_Table, rose#2022).
   --
   --  Endpoint ids come from the source, so --endpoints FILE, which named
   --  a table of them, is accepted and ignored, with a warning.

   use Ada.Strings.Unbounded;

   package String_Vectors is
     new Ada.Containers.Indefinite_Vectors (Positive, String);

   procedure Usage;

   Files            : String_Vectors.Vector;
   Output_Directory : Unbounded_String := To_Unbounded_String (".");
   Target           : Idle.Targets.Target := Idle.Targets.Default_Target;
   Syntax_Only      : Boolean := False;
   Check_Only       : Boolean := False;
   List_Only        : Boolean := False;
   List_Fields      : Boolean := False;
   List_Views       : Boolean := False;
   Member_Table     : Boolean := False;
   Command_Clients  : Boolean := False;
   Host_Backings    : Unbounded_String;
   Arguments_OK     : Boolean := True;
   Index            : Positive := 1;

   -----------
   -- Usage --
   -----------

   procedure Usage is
   begin
      Ada.Text_IO.Put_Line
        (Ada.Text_IO.Standard_Error,
         "usage: idle [--syntax-only | --check | --list-endpoints"
         & " | --list-fields | --list-views | --member-table]"
         & " [--target TARGET] [--command-client] [--host-backings FILE]"
         & " [-I DIRECTORY]... [-o DIRECTORY]"
         & " FILE.idl...");
      Ada.Text_IO.Put_Line
        (Ada.Text_IO.Standard_Error,
         "targets: " & Idle.Targets.Names
         & " (default " & Idle.Targets.Name (Idle.Targets.Default_Target)
         & ")");
   end Usage;

begin
   while Index <= Ada.Command_Line.Argument_Count loop
      declare
         Argument : constant String := Ada.Command_Line.Argument (Index);
      begin
         if Argument = "--syntax-only" then
            Syntax_Only := True;
         elsif Argument = "--check" then
            Check_Only := True;
         elsif Argument = "--list-endpoints" then
            List_Only := True;
         elsif Argument = "--list-fields" then
            List_Fields := True;
         elsif Argument = "--list-views" then
            List_Views := True;
         elsif Argument = "--member-table" then
            Member_Table := True;
         elsif Argument = "--command-client" then
            Command_Clients := True;
         elsif Argument = "--endpoints" or else Argument = "-o"
           or else Argument = "--target" or else Argument = "-I"
           or else Argument = "--host-backings"
         then
            if Index = Ada.Command_Line.Argument_Count then
               Ada.Text_IO.Put_Line
                 (Ada.Text_IO.Standard_Error,
                  "idle: " & Argument & " needs a value");
               Arguments_OK := False;
            else
               Index := Index + 1;
               declare
                  Value : constant String := Ada.Command_Line.Argument (Index);
               begin
                  if Argument = "-o" then
                     Output_Directory := To_Unbounded_String (Value);
                  elsif Argument = "-I" then
                     Idle.Hierarchy.Add_Search_Directory (Value);
                  elsif Argument = "--host-backings" then
                     Host_Backings := To_Unbounded_String (Value);
                  elsif Argument = "--target" then
                     if not Idle.Targets.Find (Value, Target) then
                        Ada.Text_IO.Put_Line
                          (Ada.Text_IO.Standard_Error,
                           "idle: unknown target " & Value
                           & "; the targets are " & Idle.Targets.Names);
                        Arguments_OK := False;
                     end if;
                  else
                     Ada.Text_IO.Put_Line
                       (Ada.Text_IO.Standard_Error,
                        "idle: warning: --endpoints is no longer used;"
                        & " endpoint ids come from the source");
                  end if;
               end;
            end if;
         elsif Argument'Length > 0 and then Argument (Argument'First) = '-'
         then
            Ada.Text_IO.Put_Line
              (Ada.Text_IO.Standard_Error,
               "idle: unknown option " & Argument);
            Arguments_OK := False;
         else
            Files.Append (Argument);
         end if;
      end;
      Index := Index + 1;
   end loop;

   if Files.Is_Empty
     or else Boolean'Pos (Syntax_Only) + Boolean'Pos (Check_Only)
             + Boolean'Pos (List_Only) + Boolean'Pos (List_Fields)
             + Boolean'Pos (List_Views) + Boolean'Pos (Member_Table) > 1
   then
      Arguments_OK := False;
   end if;

   if Command_Clients
     and then Idle.Targets."/=" (Target, Idle.Targets.User_Target)
   then
      Ada.Text_IO.Put_Line
        (Ada.Text_IO.Standard_Error,
         "idle: --command-client needs --target user");
      Arguments_OK := False;
   end if;

   if Host_Backings /= Null_Unbounded_String
     and then Idle.Targets."/=" (Target, Idle.Targets.Host_Target)
   then
      Ada.Text_IO.Put_Line
        (Ada.Text_IO.Standard_Error,
         "idle: --host-backings needs --target host");
      Arguments_OK := False;
   end if;

   if not Arguments_OK then
      Usage;
      Ada.Command_Line.Set_Exit_Status (Ada.Command_Line.Failure);
      return;
   end if;

   if Host_Backings /= Null_Unbounded_String then
      Idle.Host_Backings.Load (To_String (Host_Backings));
   end if;

   declare
      Items        : Idle.Hierarchy.Interface_Vectors.Vector;
      Parse_Errors : Natural;

      procedure List (Item : Idle.Syntax.Interface_Declaration);
      --  Write the id and canonical form of Item, its subprograms and its
      --  records.

      procedure List_Record_Fields (Item : Idle.Syntax.Interface_Declaration);
      --  Write the fields of each record of Item.

      ----------
      -- List --
      ----------

      procedure List (Item : Idle.Syntax.Interface_Declaration) is
         procedure Put (Id : Idle.Endpoints.Endpoint_Id; Form : String);

         ---------
         -- Put --
         ---------

         procedure Put (Id : Idle.Endpoints.Endpoint_Id; Form : String) is
         begin
            Ada.Text_IO.Put_Line (Idle.Endpoints.Image (Id) & "  " & Form);
         end Put;

      begin
         Put (Idle.Endpoints.Interface_Id (Item),
              Idle.Endpoints.Interface_Form (Item));
         for Subprogram of Item.Subprograms loop
            Put (Idle.Endpoints.Subprogram_Id (Item, Subprogram),
                 Idle.Endpoints.Subprogram_Form (Item, Subprogram));
         end loop;

         --  The type id of each record (idle#114).
         for Declared of Item.Types loop
            if Idle.Syntax."=" (Declared.Kind, Idle.Syntax.Record_Type) then
               Put (Idle.Endpoints.Record_Id (Item, Declared),
                    Idle.Endpoints.Record_Form (Item, Declared));
            end if;
         end loop;
      end List;

      ------------------------
      -- List_Record_Fields --
      ------------------------

      procedure List_Record_Fields
        (Item : Idle.Syntax.Interface_Declaration)
      is
      begin
         for Declared of Item.Types loop
            if Idle.Syntax."=" (Declared.Kind, Idle.Syntax.Record_Type) then
               for Index in 1 .. Declared.Fields.Last_Index loop
                  Ada.Text_IO.Put_Line
                    (Idle.Endpoints.Field_Form (Item, Declared, Index));
               end loop;
            end if;
         end loop;
      end List_Record_Fields;

   begin

      for File of Files loop
         declare
            Errors_Before : constant Natural :=
                              Idle.Diagnostics.Error_Count;
            Item          : constant Idle.Syntax.Interface_Declaration :=
                              Idle.Parser.Parse_File (File);
         begin
            Items.Append (Item);
            if Idle.Diagnostics.Error_Count = Errors_Before then
               if Syntax_Only or else Check_Only or else Member_Table then
                  null;
               elsif List_Only then
                  if Item.Kind in Idle.Syntax.Interface_Unit then
                     List (Item);
                  end if;
               elsif List_Fields then
                  if Item.Kind in Idle.Syntax.Interface_Unit then
                     List_Record_Fields (Item);
                  end if;
               elsif List_Views then
                  if Item.Kind in Idle.Syntax.Interface_Unit then
                     Idle.Targets.Kernel.List_Views (Item);
                  end if;
               else
                  Idle.Targets.Kernel.Generate
                    (Item, To_String (Output_Directory), Target,
                     Command_Clients);
               end if;
            end if;
         end;
      end loop;

      Parse_Errors := Idle.Diagnostics.Error_Count;
      if Check_Only and then Parse_Errors = 0 then
         Idle.Check.Check_All (Items);
      end if;
      if Member_Table and then Parse_Errors = 0 then
         Idle.Member_Table.Write (Items, To_String (Output_Directory));
      end if;
   end;

   if Idle.Diagnostics.Error_Count > 0 then
      Ada.Command_Line.Set_Exit_Status (Ada.Command_Line.Failure);
   end if;
end Idle.Main;
