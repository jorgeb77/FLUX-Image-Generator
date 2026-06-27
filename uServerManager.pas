unit uServerManager;

interface

uses
  Winapi.Windows, System.SysUtils, System.Classes, System.Threading,
  System.IOUtils, System.Net.HttpClient, System.JSON;

type
  TServerStatus = (ssOffline, ssIniciando, ssCargando, ssListo, ssError);

  TServerHealth = record
    ModeloCargado : Boolean;
    ProgresoCarga : Integer;
    Mensaje       : string;
    Generando     : Boolean;
    PasoActual    : Integer;
    PasosTotales  : Integer;
  end;

  TStatusEvent = procedure(Sender: TObject; Status: TServerStatus;
    const Mensaje: string; Progreso: Integer) of object;

  TServerManager = class
  private
    FProcessInfo    : TProcessInformation;
    FProcessStarted : Boolean;
    FStatus         : TServerStatus;
    FOnStatus       : TStatusEvent;
    FPuerto         : Integer;
    FVenvPath       : string;
    FScriptPath     : string;
    FMonitorTask    : ITask;
    FActivo         : Boolean;
    FHFToken        : string;
    FDispositivo    : string;
    FModelosPath    : string;

    function GetBaseURL : string;
    procedure FireStatus(Status: TServerStatus; const Msg : string; Progreso : Integer = 0);
    function LanzarProceso(const CmdLine : string) : Boolean;
    procedure BucleMonitor;
    function ConsultarHealth(out Health : TServerHealth) : Boolean;
    function ConstruirComando : string;
    function BuscarPython : string;

  public
    constructor Create;
    destructor Destroy; override;

    procedure Start;
    procedure Stop;
    function EstaListo : Boolean;
    function ObtenerHealth(out Health : TServerHealth) : Boolean;

    property BaseURL : string read GetBaseURL;
    property Puerto : Integer read FPuerto write FPuerto;
    property VenvPath : string read FVenvPath write FVenvPath;
    property ScriptPath : string read FScriptPath write FScriptPath;
    property HFToken : string read FHFToken write FHFToken;
    property Dispositivo : string read FDispositivo write FDispositivo;
    property ModelosPath : string read FModelosPath write FModelosPath;
    property OnStatus : TStatusEvent read FOnStatus write FOnStatus;
  end;

implementation

{ TServerManager }

constructor TServerManager.Create;
begin
  inherited;
  FPuerto       := 8787;
  FDispositivo  := 'auto';
  FActivo       := False;
  FProcessStarted := False;
  FStatus       := ssOffline;
  ZeroMemory(@FProcessInfo, SizeOf(FProcessInfo));
end;

destructor TServerManager.Destroy;
begin
  Stop;
  inherited;
end;

function TServerManager.GetBaseURL : string;
begin
  Result := Format('http://127.0.0.1:%d', [FPuerto]);
end;

procedure TServerManager.FireStatus(Status : TServerStatus; const Msg : string; Progreso : Integer);
begin
  FStatus := Status;
  if Assigned(FOnStatus) then
    TThread.Synchronize(nil, procedure
    begin
      FOnStatus(Self, Status, Msg, Progreso);
    end);
end;

function TServerManager.BuscarPython : string;
var
  PythonExe : string;
begin
  PythonExe := TPath.Combine(FVenvPath, 'Scripts\python.exe');

  if TFile.Exists(PythonExe) then
    begin
      Result := PythonExe;
      Exit;
    end;

  Result := 'python';
end;

function TServerManager.ConstruirComando : string;
var
  PythonExe : string;
begin
  PythonExe := BuscarPython;
  Result := Format('"%s" "%s" --puerto %d --dispositivo %s',
                   [PythonExe, FScriptPath, FPuerto, FDispositivo]);

  if FHFToken <> '' then
    Result := Result + Format(' --token "%s"', [FHFToken]);

  if FModelosPath <> '' then
    Result := Result + Format(' --modelos "%s"', [FModelosPath]);
end;

function TServerManager.LanzarProceso(const CmdLine : string) : Boolean;
var
  StartInfo : TStartupInfo;
  CmdBuf    : array[0..4095] of Char;
  DirTrab   : string;
begin
  ZeroMemory(@StartInfo, SizeOf(StartInfo));
  StartInfo.cb          := SizeOf(StartInfo);
  StartInfo.dwFlags     := STARTF_USESHOWWINDOW;
  StartInfo.wShowWindow := SW_HIDE; // Ocultar la ventana

  StrPCopy(CmdBuf, CmdLine);
  DirTrab := TPath.GetDirectoryName(FScriptPath);

  // Usamos CREATE_NO_WINDOW para que no aparezca la terminal negra
  Result := CreateProcess(nil,CmdBuf,nil,nil,False,CREATE_NO_WINDOW,
                          nil,PChar(DirTrab),StartInfo,FProcessInfo);
end;

function TServerManager.ConsultarHealth(out Health : TServerHealth) : Boolean;
var
  Client   : THTTPClient;
  Response : IHTTPResponse;
  JSON     : TJSONObject;
begin
  Result := False;
  Health.ModeloCargado := False;
  Health.ProgresoCarga := 0;
  Health.Mensaje       := '';
  Health.Generando     := False;
  Health.PasoActual    := 0;
  Health.PasosTotales  := 0;

  Client := THTTPClient.Create;
  try
    Client.ConnectionTimeout := 2000;
    Client.ResponseTimeout   := 3000;
    try
      Response := Client.Get(GetBaseURL + '/health');
      if Response.StatusCode = 200 then
        begin
          JSON := TJSONObject.ParseJSONValue(Response.ContentAsString) as TJSONObject;
          if Assigned(JSON) then
            try
              Health.ModeloCargado := JSON.GetValue<Boolean>('modelo_cargado', False);
              Health.ProgresoCarga := JSON.GetValue<Integer>('progreso', 0);
              Health.Mensaje       := JSON.GetValue<string>('mensaje', '');
              Health.Generando     := JSON.GetValue<Boolean>('generando', False);
              Health.PasoActual    := JSON.GetValue<Integer>('paso', 0);
              Health.PasosTotales  := JSON.GetValue<Integer>('pasos_totales', 0);
              Result := True;
            finally
              JSON.Free;
            end;
        end;
    except
      // Servidor aun no responde o timeout
    end;
  finally
    Client.Free;
  end;
end;

function TServerManager.ObtenerHealth(out Health : TServerHealth) : Boolean;
begin
  Result := ConsultarHealth(Health);
end;

procedure TServerManager.BucleMonitor;
var
  Health   : TServerHealth;
  Intentos : Integer;
begin
  Intentos := 0;
  FireStatus(ssIniciando, 'Iniciando servidor Python...', 0);

  while FActivo do
    begin
      if ConsultarHealth(Health) then
        begin
          if Health.ModeloCargado and (Health.ProgresoCarga >= 100) then
            begin
              FireStatus(ssListo, Health.Mensaje, 100);
              Break;
            end
          else
            FireStatus(ssCargando, Health.Mensaje, Health.ProgresoCarga);
        end
      else
        begin
          Inc(Intentos);
          if Intentos <= 5 then
            FireStatus(ssIniciando, 'Esperando que el servidor responda...', 0);
        end;

      Sleep(2000);
    end;
end;

procedure TServerManager.Start;
var
  CmdLine : string;
begin
  if FActivo then
    Exit;

  FActivo := True;
  CmdLine := ConstruirComando;

  FProcessStarted := LanzarProceso(CmdLine);

  if not FProcessStarted then
    begin
      FireStatus(ssError, 'No se pudo iniciar el servidor Python. Verifica el entorno virtual.', 0);
      Exit;
    end;

  FMonitorTask := TTask.Create(procedure
  begin
    BucleMonitor;
  end);

  FMonitorTask.Start;
end;

procedure TServerManager.Stop;
begin
  FActivo := False;

  if FProcessStarted and (FProcessInfo.hProcess <> 0) then
    begin
      TerminateProcess(FProcessInfo.hProcess, 0);
      CloseHandle(FProcessInfo.hProcess);
      CloseHandle(FProcessInfo.hThread);
      FProcessStarted := False;
      ZeroMemory(@FProcessInfo, SizeOf(FProcessInfo));
    end;
end;

function TServerManager.EstaListo : Boolean;
begin
  Result := FStatus = ssListo;
end;

end.
