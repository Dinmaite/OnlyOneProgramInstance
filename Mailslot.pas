unit Mailslot;

interface

uses System.Classes, Winapi.Windows, SysUtils;

type
  TCallBackProc = procedure(Mess: AnsiString);

  TMailslotServer = class(TThread)
  strict private
    FServerHandle: THandle;
    FBuffer: array of AnsiChar;
  strict protected
    procedure Execute; override;
  public
    CallBackProcedure: TCallBackProc;

    constructor Create(const Name: string);
    destructor Destroy; override;
  end;

  TMailSlotClient = class
  strict private
    FClientHandle: THandle;
    FBuffer: AnsiString;
  public
    procedure SendMessage(const Mess: string);

    constructor Create(const Name: string);
    destructor Destroy; override;
  end;

implementation

const
  MaxMessageLength: DWORD = 424;

  { TMailslotServer }

constructor TMailslotServer.Create(const Name: string);
var
  lName: string;
begin
  inherited Create(False);

  if Name.Contains('mailslot') then
    lName := Name
  else
    lName := '\\.\mailslot\' + Name;

  FServerHandle := CreateMailslot(PWideChar(lName), MaxMessageLength, 100, nil);
  SetLength(FBuffer, MaxMessageLength);
  FreeOnTerminate := True;
end;

destructor TMailslotServer.Destroy;
begin
  CloseHandle(FServerHandle);
  inherited;
end;

procedure TMailslotServer.Execute;
var
  MessageSize, MessageNum, ReadedBytes: DWORD;
  Mess: AnsiString;
begin
  while not Terminated do
  begin
    Sleep(1000);
    if not GetMailslotInfo(FServerHandle, nil, MessageSize, @MessageNum, nil)
    then
      Continue;

    if MessageNum = 0 then
      Continue;

    if not ReadFile(FServerHandle, FBuffer[0], MessageSize, ReadedBytes, nil)
    then
      Continue;

    if Assigned(CallBackProcedure) then
    begin
      SetString(Mess, PAnsiChar(FBuffer), ReadedBytes);
      Synchronize(
        procedure
        begin
          CallBackProcedure(Mess)
        end);
    end;
  end;
end;

{ TMailSlotClient }

constructor TMailSlotClient.Create(const Name: string);
var
  lName: string;
begin
  if Name.Contains('mailslot') then
    lName := Name
  else
    lName := '\\.\mailslot\' + Name;

  FClientHandle := CreateFile(PWideChar(lName), GENERIC_READ or GENERIC_WRITE,
    0, nil, CREATE_NEW, 0, 0);
end;

destructor TMailSlotClient.Destroy;
begin
  CloseHandle(FClientHandle);
  inherited;
end;

procedure TMailSlotClient.SendMessage(const Mess: string);
var
  WritedBytes: DWORD;
begin
  FBuffer := AnsiString(Mess);
  WriteFile(FClientHandle, FBuffer[1], Length(FBuffer), WritedBytes, nil)
end;

end.
