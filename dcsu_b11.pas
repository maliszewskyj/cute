unit DCSU_B11;



interface

uses DCSU_A11, serial, crt, baseunix, termio, unix, sysutils;

const
  {delays}                 {note: resolution limited to 55 ms !}
  delay_afterinit  = 50;  {n x ms delay after initport command}
  delay_afterput   = 50;  {n x ms delay after putstring command}
  delay_afterget   = 50;  {n x ms delay after getstring command}
  delay_beforedone = 50;  {n x ms delay before doneport command}
  delay_afterdone  = 10;  {n x ms delay after  doneport command}
  delay_afterflush = 50;  {n x ms delay after  flushinbuffer}

  timeout_put         =  50;  {(n+1) x 55ms = timeout period for putstring command}
  timeout_get_chopper =  50;  {(n+1) x 55ms = timeout period for getstring command}
  timeout_get_host    =  100;  {(n+1) x 55ms = timeout period for getstring command}

  { Error Codes for host communication }
  HCMD_FRAME_ERROR            = 1;
  HCMD_CHECKSUM_ERROR         = 2;
  HCMD_UNKNOWN_COMMAND        = 3;
  HCMD_WRONG_PARAMETER_NUMBER = 4;
  HCMD_ILLEGAL_PARAMETER      = 5;
  HCMD_OUT_OF_RANGE           = 6;

  {modified Feb 2006: refspeed+NoOfChoppers*(numerator+denominator)}
  HostMaxPar =1+2*NoOfChoppers;  { max number of parameters send from host }

type
  HostCmdParType  = record
                      count  : integer;
                      par    : array[1..HostMaxPar] of string;
                    end;

  CmdStatusType = (cst_waiting, cst_started, cst_complete, cst_error_frm, cst_error_chk);

  CmdType = (RMS, RNS, RAS, RNP, RAP, RGW, RLC, RRS, RSC, RCD, RDC, RAV,RCO,
             SMS, SPH, SGW, SSR, SCD, SCO);

var
   timer : array[1..10] of QWord;
   { timer : array[1..10] of time_t; }
   tickspersec : QWord;

function  CalcCheckSum(command : string):word;

procedure host_cmd_ok  (DataPort:TSerialHandle;DataMode:boolean;cmdstr: string; var Apro: AproType);

procedure host_echo_cmd(DataPort:TSerialHandle;DataMode:boolean; parameter: string; var Apro: AproType);

procedure split_param(parameter:string; var  HostPar : HostCmdParType);

procedure putdatastring(DataPort:TSerialHandle;Data:string;var apro:aprotype);

procedure host_cmd_error(DataPort:TSerialHandle; DataMode:boolean; Errorcode: integer;cmdstr: string; var Apro: AproType);

{ Timer Procedures }

procedure CalibrateTimer;

procedure NewTimer(_timer: integer; ticks: integer);

procedure NewTimerSecs(_timer: integer; sec: integer);

function TimerExpired(_timer: integer) : boolean;

{ Additional Serial Procedures }
function SerReadTerminatorTimeout(Handle: TSerialHandle; terminator: char; var Buffer: string; count, msec: LongInt) :LongInt;

function InBuffUsed(Handle: TSerialHandle) : integer;

{----------------------------------------------------------------------------}
{----------------------------------------------------------------------------}
{----------------------------------------------------------------------------}

implementation


function CalcCheckSum(command : string):word;
var
  i,l  : integer;
  sum  : word;
begin

  sum := 0;
  l := length(command);
  i:=2;
  while ((i<=l) and (command[i]<>'{') and (command[i]<>'}')) do
  begin
    sum:=sum+ord(command[i]);
    i := i+1;
  end;

  CalcCheckSum := sum;

end;

{----------------------------------------------------------------------------}

procedure host_cmd_ok(DataPort:TSerialHandle;DataMode:boolean;cmdstr: string; var Apro: AproType);
var
 datastring : string;
 transmitstring : string;

begin
    transmitstring:='#'+cmdstr+':OK';
    str(CalcCheckSum(transmitstring),datastring);
    transmitstring:=transmitstring+'{'+datastring+'}$';
    PutDataString(DataPort, transmitstring, Apro);

    if Datamode then
    begin
      writeln(time2string,' Send to Host:',transmitstring);
      writeln('__________________________________________________________________');
    end;

end;

{----------------------------------------------------------------------------}


procedure host_echo_cmd(DataPort:TSerialHandle;DataMode:boolean; parameter: string; var Apro: AproType);
var
 datastring : string;
 transmitstring : string;

begin
    transmitstring:='#ECH:'+parameter;
    str(CalcCheckSum(transmitstring),datastring);
    transmitstring:=transmitstring+'{'+datastring+'}$';
    PutDataString(DataPort, transmitstring, Apro);

    if Datamode then
    begin
      writeln(time2string,' Send to Host:',transmitstring);
      writeln('__________________________________________________________________');
    end;

end;

{----------------------------------------------------------------------------}

procedure split_param(parameter:string; var  HostPar : HostCmdParType);
var
 i    : integer;
 para : string;       {parameter string without spaces}
 ch   : char;
begin

  {remove all spaces }
  para:='';


  for i:= 1 to length(parameter) do
  begin
    ch :=parameter[i];
    if (ch <>' ') then para:=para+ch;
  end;

  {reset counter and parameterstrings}
  HostPar.count := 0;
  for i:=1 to HostMaxPar do HostPar.par[i] := '';


  if (length(para)>0) then
  begin
    HostPar.count := 1;
    for i:=1 to length(para) do
    begin
      ch := para[i];
      if (ch <>':') then
      begin
        if (HostPar.count <= HostMaxPar)  {add next char. to parameter string}
        then  HostPar.par[HostPar.count]:=HostPar.par[HostPar.count]+ch;
      end
      else HostPar.count := HostPar.count + 1;   {incr. counter (next chopper)}
    end;
  end;

  if (HostPar.count > HostMaxPar) then HostPar.count:= HostMaxPar;


end;

{----------------------------------------------------------------------------}

procedure putdatastring(DataPort:TSerialHandle;Data:string;var Apro:aprotype);
  var
     putretn, lput : integer;
     i : integer;
     putbuff : array [0..255] of byte;
begin
  {before writing new data to the chopper controller,}
  {the outbuffer should be empty}
  SerFlushOutput(DataPort);

  {send the string to the serial interface, note ASYNC Prof. 2.03}
  { PutStringTimeOut(DataPort,Data,Timeout_put); }
  {writeln(Data);}

  lput := length(Data);
  for i := 0 to lput-1 do
      begin
      putbuff[i] := byte(Data[i+1]);
      end;

  putretn := SerWrite(DataPort,putbuff,lput);
  {ÊC needs at least 5 msec for data handling !!!}
  delay(5);

  {saving the status of the port}
  if (putretn <> length(Data)) then
    Apro.PutStatus    :=-1
  else
    Apro.PutStatus    := 0;
  Apro.OutBufferUsed:=0; { FakeOut }

end;  {proc. putdatastring}

{----------------------------------------------------------------------------}



procedure host_cmd_error(DataPort:TSerialHandle; DataMode:boolean; Errorcode: integer;cmdstr: string; var Apro: AproType);
var
 datastring : string;
 transmitstring : string;

begin
    str(Errorcode,datastring);
    transmitstring:='#ERR:'+cmdstr+':'+datastring;
    str(CalcCheckSum(transmitstring),datastring);
    transmitstring:=transmitstring+'{'+datastring+'}$';
    PutDataString(DataPort, transmitstring, Apro);
    if Datamode then
    begin

      writeln(' Send to Host:',transmitstring);
      writeln('__________________________________________________________________');
    end;

end;

procedure CalibrateTimer;
var
    t1, t2: QWord;
    outstr : string;
begin
    t1 := GetTickCount64;
    sleep(1000);
    t2 := GetTickCount64;
    tickspersec := t2 - t1;
    outstr := 'Tickspersec = ' + inttostr(tickspersec);
    { writeln(outstr); }
    sleep(2000);
end;

procedure NewTimer(_timer: integer; ticks: integer);
var
t : QWord;

begin
    t := GetTickCount64;
    {t := fptime;}
    timer[_timer] := t + ticks;

end;

procedure NewTimerSecs(_timer: integer; sec: integer);
var
    t : QWord;
    { t : time_t;}
begin
    t := GetTickCount64;
    timer[_timer] := t + tickspersec*sec;

end;

function TimerExpired(_timer: integer) : boolean;
var
    t: QWord;
begin
    t := GetTickCount64;
    TimerExpired := false;
    if (timer[_timer] < t) then
    begin
      TimerExpired := true;
    end;
end;

function SerReadTerminatorTimeout(Handle: TSerialHandle; terminator: char; var Buffer: string; count, msec: LongInt) :LongInt;
var
    readset: TFDSet;
    selectTimeout: TTimeVal;
    uSecOnEntry, uSecElapsed: QWOrd;
    localbuff : array [0..255] of byte;
    inlen : integer;
    testchar : char;
    debugstr: string;

    function now64uSec: QWord;
    var   tv: timeval;

    begin
      fpgettimeofday(@tv, nil);
      result := tv.tv_sec * 1000000 + tv.tv_usec
    end { now64uSec } ;

begin
    fpFD_ZERO(readSet);
    fpFD_SET(Handle, readSet);
    selectTimeout.tv_sec := mSec div 1000;
    selectTimeout.tv_usec := (mSec mod 1000) * 1000;
    result := 0;
    uSecOnEntry := now64uSec;

// Note: this variant of fpSelect() is a thin wrapper around the kernel's syscall.
// In the case of Solaris the syscall DOES NOT update the timeout parameter.
    inlen:= 0;
    SerReadTerminatorTimeout := -1; { Default is error }
    { writeln('SerReadTerminatorTimeout'); }
    while fpSelect(Handle + 1, @readSet, nil, nil, @selectTimeout) > 0 do begin
      result := fpRead(Handle,localbuff, 1);
      testchar := char(localbuff[0]);
      inc(inlen);
      debugstr := 'Buffer[' + inttostr(inlen) + '] = ' + testchar;
      { writeln(debugstr); }
      Insert(testchar,Buffer,inlen);

      if inlen = count then
      begin
        SerReadTerminatorTimeout := -10;
        break;
      end;
      if testchar=terminator then
      begin
        SerReadTerminatorTimeout := inlen;
        break;
      end;

      uSecElapsed := now64uSec - uSecOnEntry;
      if (result >= count) or (uSecElapsed >= mSec * 1000) then
        break;
      selectTimeout.tv_sec := (mSec * 1000 - uSecElapsed) div 1000000;
      selectTimeout.tv_usec := (mSec * 1000 - uSecElapsed) mod 1000000;
    end;
    { writeln(Buffer); }
end { SerReadTimeout } ;

function InBuffUsed(Handle: TSerialHandle) : integer;
var
    bytesatport : integer;
    retn: integer;
begin
    retn := fpIOCtl(Handle,FIONREAD,@bytesatport);
    InBuffUsed := bytesatport;
end;


end.

