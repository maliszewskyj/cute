program DCS_chopper_control;

{April 20, 2006: new HOST command RCD/SCD : read/set coincidence delay}
{April 19, 2006: new HOST read command RMS }
{April 03, 2006: delay for coincidence}

{ COP 004: proc calculate_mean modified: }
{ > replaced by >= and < replaced by <=  }

{ COP 005: fehlerhafte Ausgabe von in- und outbuffused}
{ in Prozedur display_serialinterface korrigiert }


{program derived from IN5 chopper program IN5_CO11}

{  contact:                          2004  }
{                                          }
{  Stephan Polachowski                     }
{  Institut ZAT                            }
{  Forschungszentrum JÅlich                }
{  D-52425 JÅlich                          }
{  Germany                                 }
{  Phone  : ++49 - (0)2461 - 61-3769       }
{  Fax    : ++49 - (0)2461 - 61-5630       }
{  E-Mail : s.polachowski@fz-juelich.de    }


{  Juelich, Jul 2004 }

{ $M 32768,0,655360 }    { Advanced compiler directives; remove spaces activate}

uses

  dos,crt,serial,DCSU_A11, DCSU_B11;


const
  ProgRelease    ='2.0';          {program release}


type
  InputType=(inprogress,cancelled,ok); {different conditions during data input}


var
  LogFile           : text;       {file that stores all chopper data}


  ComnameChopper    : string;
  ComnameHost       : string;
  ComPortChopper    : TSerialHandle;
  ComPortHost       : TSerialHandle;
  DataUpDateTimer   : integer;      {used to update data output on screen}
  LogfileTimer      : integer;      {used to make regular logfile entries}
  StatisticsTimer   : integer;      {used to update statistical evaluation of phase values}


  CheckSumOK        : boolean;    {is true as long as CheckSum is ok}
  PhaseFilesOK      : boolean;    {is true when files for phase storage are ready for read and write operations}
  LogFileOK         : boolean;    {is true when logfile is created and ready for write operations}

  p,q               : integer;    {various counters}
  ch                : char;       {a character}
  OldLogFileDate    : string;     {date of the previous Logile}

  CoincidenceStatus      : word;  {this variable stores temporarily which chopper is the }
                                  {leading one and which coincidence counters are active or passive}

  DeviceNo          : byte;       {device number is a counter for the devices: choppers,reference,host}
  DeviceOnline      : array[0..NoOfChoppers] of boolean;

  {new dec 2005}
  host_cmd_status   : CmdStatusType;
  host_cmd_buffer   : string;
  host_cmd          : string;

  {new sep 2018}


{----------------------------------------------------------------------------}


procedure AssignComPort;
{assigns Com1 and/or Com2 to Choppers and/or Host}

var
  k           : byte;
  ch          : char;
  InitStatus  : word;
  InputStatus : InputType;
  Parity      : TParityType;
  Flags       : TSerialFlags;

  {........................................................}

  procedure cancel_program(device:string;ComName:string);

  begin
    if comname=comnamechopper then window(10,12,70,20)
                              else window(10, 3,70,11);

    textattr:=white+16*black; clrscr;
    gotoxy( 2,2);   write('Fatal Error after ''InitPort''');
    gotoxy( 2,4);   write('ComPort to ',device,' has been set to : ',ComName);
    { gotoxy( 2,6);   write('Error ',InitStatus,': ',statusstr(InitStatus)); }
    gotoxy(12,9);   write('hit <CR> to quit program!');
    readln;
    halt;
  end;

  {........................................................}


begin
  MenuScreen('Welcome to the Chopper Operating Program '+progrelease);

  {initialization of serial port to electronics}
  textattr:=LightGray+16*Blue;
  gotoxy(22,22);  write(chr(16),' use ',chr(24),chr(25),' or space bar to place cursor');
  gotoxy(22,24);  write(chr(16),' and return key to continue ');


  {input of interface for communication with choppers}
  gotoxy(19, 3);  write('Please enter the serial port of this computer');
  gotoxy(19, 4);  write('you will use to communicate with the ');
  textattr:=yellow+16*blue;
  write('Choppers');


  InputStatus:=inprogress;
  k:=0;

  repeat
    textattr:=Blue+16*Cyan;
    gotoxy(30,6);  write(' /dev/ttyChopper');
    gotoxy(30,7);  write(' /dev/ttyHost   ');
    gotoxy(30,8);  write('  quit program  ');

    textattr:=Black+16*LightCyan;
    gotoxy(30,6+k);
    case k of
         0 : write(' /dev/ttyChopper');
         1 : write(' /dev/ttyHost   ');
         2 : write('  quit program  ');
    end;

    repeat until keypressed;

    if keypressed then
    begin
      ch:=readkey;
      case ord(ch) of
        27 : halt;                       {esc key terminates program}
        13 : InputStatus:=OK;            {carriage return}
        32 : k:=(k+1) mod 3;             {space bar}
         0 : begin
               ch:=readkey;
               case ord(ch) of
                 72,77 : k:=(k+2) mod 3;   { up   or right arrow}
                 75,80 : k:=(k+1) mod 3;   { down or left  arrow}
               end;
             end;
      end;
    end;
  until InputStatus=OK;


  case k of
       0  :  ComNameChopper:='/dev/ttyChopper'; { Com1; }
       1  :  ComNameChopper:='/dev/ttyHost';    { Com2; }
       2  :  halt;                    {cursor on 'quit'}
  end;

  ComPortChopper := SerOpen(ComNameChopper);
  if ComPortChopper<0 then cancel_program('Choppers',ComNameChopper);
  Flags := [ ];
  SerSetParams(ComPortChopper,BaudRate2Chopper,8,NoneParity,1,Flags);

  textattr:=LightGray+16*Blue;
  gotoxy(22,12);                write('Do you intend to use ');
  textattr:=yellow+16*blue;     write(ComNameHost);
  textattr:=lightgray+16*blue;  write(' of this');
  gotoxy(16,13);                write('computer to communicate with a ');
  textattr:=yellow+16*blue;     write('Host-Computer');

  InputStatus:=inprogress;
  k:=0;

  repeat
    textattr:=Blue+16*Cyan;
    gotoxy(30,15);  write('      NO        ');
    gotoxy(30,16);  write('      YES       ');
    gotoxy(30,17);  write('  quit program  ');

    textattr:=Black+16*LightCyan;
    gotoxy(30,15+k);
    case k of
         0 : write('      NO        ');
         1 : write('      YES       ');
         2 : write('  quit program  ');
    end;

    repeat until keypressed;

    if keypressed then
    begin
      ch:=readkey;
      case ord(ch) of
        27 : halt;                   {esc key terminates program}
        13 : InputStatus:=OK;        {carriage return}
        32 : k:=(k+1) mod 3;         {space bar}
         0 : begin
               ch:=readkey;
               case ord(ch) of
                 72,77 : k:=(k+2) mod 3;   { up   or right arrow}
                 75,80 : k:=(k+1) mod 3;   { down or left  arrow}
               end;
             end;
      end;
    end;
  until InputStatus=OK;

  case k of
       0  :  Host.Online:=false;
       1  :  Host.Online:=true;
       2  :  halt;                   {cursor on 'quit'}
  end;

  if Host.Online then
  begin
    ComNameHost:='/dev/ttyHost';
    ComPortHost:=SerOpen(ComNameHost);
    delay(delay_afterinit);
    if ComPortHost<0 then cancel_program('Host',ComNameHost);
    Flags := [ ];
    SerSetParams(ComPortHost,BaudRate2Host,8,NoneParity,1,Flags);

  end;

end; {proc AssignComPort}

{----------------------------------------------------------------------------}

procedure Data2LogFile(number:byte;comment:string);
{writes all data of chopper[number] and a comment to the logfile}

begin

  with chopper[number] do
  begin
    writeln(logfile,date2string,' at ',time2string);
    writeln(logfile,'Chopper ',Name,'  -  ',comment);
    writeln(logfile,'speed:',actspeed,
                        ' [',nomspeed:1:0,']',
                    '   phase:',inttics2degree(ActPhase.HW,ActPhase.LW,nomspeed):3:2,
                        ' [',inttics2degree(NomPhase.HW,NomPhase.LW,nomspeed):3:2,']',
                    '   meanphase:',realtics2degree(statistics.mean,statistics.statspeed):3:2,
                               '+/-',realtics2degree(statistics.dev ,statistics.statspeed):4:3,
                    '   out:',outage2percent(outagecounter):3:2,
                    '   azv:',data2azvolt(azvoltage):2:1,
                    '   curr:',data2drvcurr(drivecurrent):2:1,
                    '   comm:',command2string(command),
                    '   status:',status);
    writeln(logfile);
  end;

end; {procedure Data2LogFile}

{----------------------------------------------------------------------------}

procedure getdatastring(DataPort:TSerialHandle;var Data:string; var apro:aprotype);

var timeout : word;
    readdata : boolean;
    getsretn : integer;
begin

  if DataPort=ComPortChopper then timeout:=timeout_get_chopper
                             else timeout:=timeout_get_host;

  Data          :='';
  Apro.GetStatus:=0;
  readdata      :=true;

  {modified Feb 2006}
  if  (DataPort=ComPortHost)    {Host }
  and (inbuffused(DataPort)=0)  {no data in buffer}
  then readdata :=false;        {don't try to read anything}

  if readdata then
  begin
    { GetStringTimeOut(DataPort,Data,255,['$'],timeout); }
    getsretn := SerReadTerminatorTimeout(DataPort,'$',Data,255,timeout);
    delay(delay_afterget);

    {saving the status of the port}
    if getsretn > 0 then
       Apro.GetStatus := 0
    else
       Apro.GetStatus := getsretn;

    Apro.InBufferUsed := InBuffUsed(DataPort);

    {after collecting data from the chopper controller,}
    {the inbuffer should be empty, if not -> clear it}
    if (Apro.InBufferUsed > 0) and (DataPort=ComPortChopper) then
    begin
      SerFlushInput(DataPort);
      delay(delay_afterflush);
    end;
  end;

end;  {proc. getdatastring}

{----------------------------------------------------------------------------}

procedure Send2RS232(ChopperNo: byte; DataId: string; DataWord: word;
                     var Apro: AproType);
{completes a Data Package and sends it to of ChopperNo via V.24 interface}

var
  StringToSend, DataString, ChopperString : string;
  putbuff : array [0..255] of byte;
  i,lput : integer;
begin

  str(ChopperNo,ChopperString);

  DataString:=dec2hex(DataWord);

  {the string consists of the start character '#', the chopper identifier, the}
  {data identifier, the data value, the checksum and the end character '$'}

  StringToSend:='#'+ ChopperString+ DataId+ DataString
                   + DoCheckSum('#'+ChopperString+DataId+DataString)+'$';

{
  textattr:=white+16*red;
  gotoxy(1,24); write(StringToSend,'  hit ''CR'' to return to procede'); clreol;
  readln;
  gotoxy(1,24); write('sending ....');
}

  {send the string to the serial interface, note ASYNC Prof. 2.03}
  { Apro.OutBufferUsed:=OutBuffUsed(ComPortChopper); }
  { PutStringTimeOut(ComPortChopper,StringToSend,Timeout_put); }
  lput := length(StringToSend);
  for i := 0 to lput - 1 do
  begin
    putbuff[i] := byte(StringToSend[i+1]);
  end;
  SerWrite(ComPortChopper,putbuff,lput);

  { needs at least 5 msec for data handling}
  delay(delay_afterput);
  {store the status of the interface to var put}
  { Apro.PutStatus:=AsyncStatus; }

end;  {procedure Send2RS232}


{----------------------------------------------------------------------------}

procedure outagecounters2zero;
var i:byte;
begin
  for i:=1 to NoOfChoppers do
  with chopper[i].OutageCounter do
  begin InGate:=0; Outgate:=0; released:=false; end;
end;



{----------------------------------------------------------------------------}

procedure reset_outage2(col,line:byte);

var
  ch             : char;
  InputStatus    : InputType;
  _Timer         : integer;
  doreset        : boolean;


begin
  ch:=' ';
  doreset := true;
  InputStatus:=InProgress;

  { NewTimerSecs(_Timer,InputPeriod div 4); }

  TextAttr:=black+16*cyan;
  gotoxy(col   ,line); write(' do you want to reset the outage counters : ');

  repeat
    TextAttr:=black+16*cyan;
    gotoxy(col+44,line); write(' yes  no ');
    gotoxy(wherex-3,wherey);

    TextAttr:=black+16*lightcyan;

    if doreset then begin gotoxy(col+44,line); write(' yes '); end
               else begin gotoxy(col+49,line); write(' no ');  end;

    gotoxy(wherex-3,wherey);

    repeat until keypressed or TimerExpired(_Timer);

    if keypressed then
    begin
      ch:=readkey;
      if ord(ch)=0
      then begin
             ch:=readkey;
             if ord(ch) in [72,75,77,80] then doreset:=not doreset; {arrow keys}
           end
      else case ord(ch) of
                  9,32    : doreset:=not doreset;  {tab, space bar}
                  27      : InputStatus:=cancelled;
                  13      : InputStatus:=OK;
           end;
    end;

  until (InputStatus<>InProgress) or timerexpired(_timer);

  if doreset and (InputStatus=ok) then OutageCounters2zero;

end; {reset_outage2}

{----------------------------------------------------------------------------}

procedure set_speed;

{ modifies the speed of the choppers; the operator is prompted to type in   }
{ a new reference speed and a ratio for all the real choppers;              }

type RatioArrayType  = array[1..NoOfChoppers] of word;

var
  i              : byte;
  NewRefSpeed    : real;
  NewRatioArray  : RatioArrayType;
  InputStatus    : InputType;
  _Timer         : integer;

  {............................................................................}


  procedure InputOfRefSpeed(var __status:InputType);
  var
    __ch      : char;
    i         : byte;
    errorcode : integer;
    __real    : real;
    __completestring: string;


  begin
    MenuScreen('Definition of Chopper Speeds');

    {display present nominal chopper speeds}
    TextAttr:=LightGray+16*Blue;

    {display current reference speed}
    gotoxy(2,3);
    write('reference speed is currently set to [rpm] : ',Reference.RefSpeed);


    {display comments and request for input}

    TextAttr:=LightGray+16*Blue;
    writeline( 7);
    writeline(21);
    gotoxy (2,22);  write('   please note:');
    gotoxy (2,23);  write('-  nominal chopper speed = reference speed x ratio');
    gotoxy (2,24);  write('-  nominal chopper speeds are restricted to ',
                           minspeed:1:0,' ... ',maxspeed:1:0,' rpm');

    TextAttr:= Yellow+16*Blue;
    gotoxy(2, 5);  write('please enter a  new reference speed [rpm] : ');

    {initialize input string and status}
    __completestring := '';
    __status := inprogress;

    {input of reference speed}
    repeat

      gotoxy(46, 5);   clreol;   write(__completestring);
      repeat until keypressed or TimerExpired(_Timer);
      if keypressed then
      begin
        __ch:=readkey;
        case ord(__ch) of
         {input of 0..9 or decimal point}
         46,48..57 : __completestring:=__completestring+__ch;
         {backspace}
                 8 : __completestring:=copy(__completestring,1,length(__completestring)-1);
         {esc key}
                27 : __status:=cancelled;
         {carriage return}
                13 : if length(__completestring)=0                   {no input}
                     then begin
                            __status:=ok;
                            write(NewRefSpeed:3:1);
                          end
                     else begin
                   {$V-}    val(__completestring,__real,errorcode);    {$V+}
                            if  (errorcode=0)
                            and (__real >= minspeed)
                            and (__real <= maxspeed)
                            then begin
                                   NewRefSpeed := __real;
                                   __status       := ok;
                                 end
                            else begin
                                   __completestring:='';
                                 end;
                          end;
        end;   {case of ord(ch)}
      end;

    until (__status=ok) or (__status=cancelled) or TimerExpired(_Timer);

  end;

  {..........................................................................}

  procedure InputOfRatios(var RatioInput:InputType);

  type RatioType       = record numerator, denominator : byte; end;
       RatioListType   = array[1..2*MaxDenominator-2] of RatioType;

  var  RatioList : RatioListType;

       i,chopperno,ListCounter,LengthofRatioList : byte;

      {........................................................................}

      procedure Search4AvailRatios;
      {at the given reference speed admissible ratios are stored to ratioset: 1/1 1/2 }
      {1/3 1/4 ... 2/3 4/5 5/6 ..., not admissible ratios are set to 1/99}

      var i,k : byte;

      begin
        {reset the ratios to 1/99}
        for k:=1 to 2*maxdenominator-2 do
        with RatioList[k] do begin numerator:=1; denominator:= 99; end;

        k:=1;

        {ratios of form 1/n}
        for i:=1 to maxdenominator do
        with RatioList[k] do
        if  (NewRefSpeed/i>=minspeed)
        and (NewRefSpeed/i<=maxspeed)
        then begin  numerator:=1;   denominator:= i;  k:=k+1 end;

        {ratios of form n-1/n}
        for i:=3 to maxdenominator do
        with RatioList[k] do
        if  (NewRefSpeed*(i-1.0)/i>=minspeed)
        and (NewRefSpeed*(i-1.0)/i<=maxspeed)
        then begin  numerator:=i-1; denominator:= i;  k:=k+1;  end;

        LengthOfRatioList:=k-1;

      end; {proc Search4AvailRatios}

      {......................................................................}

      procedure CheckKey(var inputstatus : inputtype; var counter : byte; maxcounter:byte);
      {evaluates the keyboard entry during input of ratios}

      var ch: char;

      begin
        ch:=readkey;

        if ord(ch)=0
        then begin
               ch :=readkey;
               case ord(ch) of
                    72,77 : if   counter<maxcounter                            {up/right arrow  }
                            then counter:=counter+1  else counter:=1;          {increase counter}
                    75,80 : if   counter>1                                     {down/left arrow }
                            then counter:=counter-1  else counter:=maxcounter; {decrease counter}
               end;
             end
             else case ord(ch) of
                       13 : inputstatus:=ok;        {carriage return}
                       27 : inputstatus:=cancelled; {esc}
                  end;
      end; {procedure CheckRatioKey}

      {......................................................................}

begin
  {display current ratios}
  textattr:=lightgray+16*blue;
  gotoxy(10,8);
  write('present ratios are set to');

  textattr:=black+16*cyan;
  for i:=1 to NoOfChoppers do
  begin
    gotoposition(1,i); gotoxy(wherex+3,wherey+5);
    with chopper[i] do
    if online then write(Name:2,' : ',ratio2string(ratio):7,'  ')
              else write(Name:2,' : ','offline','  ');
  end;


  Search4AvailRatios;

  if LengthOfRatioList=0  {no ratios found for the given ref speed}
  then begin
         textattr:=white+16*red;
         gotoxy(40,13); write('no admissible chopper ratios found ');
         gotoxy(40,14); write('  for the given reference speed !  ');
         gotoxy(40,15); write('   - hit any key to continue -     ');
         RatioInput:=cancelled;
         repeat until keypressed or TimerExpired(_Timer);
       end
  else begin
         {reset chopper ratios to 1/1}
         for i:=1 to NoOfChoppers do NewRatioArray[i]:=ratio2code(1,1);

         {reset input status}
         RatioInput:=inprogress;

         {request for input}
         gotoxy(41, 8);  textattr:=yellow+16*blue;
         write('please enter new ratios (use ',chr(24),chr(25),' and CR)');

         for ChopperNo:=1 to NoOfChoppers do
         if Chopper[ChopperNo].online and (RatioInput<>cancelled) then
         begin
           ListCounter:=1;
           repeat
             gotoposition(2,chopperno); gotoxy(wherex,wherey+5);
             textattr:=black+16*lightcyan;

             with RatioList[ListCounter] do
             write(Chopper[ChopperNo].name:2,' :   ',
                   Numerator:2,'/',Denominator:2,'  ');  gotoxy(wherex-2,wherey);


             RatioInput := inprogress;

             repeat until keypressed or TimerExpired(_Timer);
             if keypressed then CheckKey(RatioInput,ListCounter,LengthOfRatioList);

             if RatioInput=ok then
             begin
               NewRatioArray[ChopperNo]:=ratio2code(RatioList[ListCounter].Denominator,
                                                    RatioList[ListCounter].Numerator);

               textattr:=black+16*cyan;
               gotoposition(2,ChopperNo); gotoxy(wherex,wherey+5);

               write(chopper[chopperno].name:2,' :   ',
                     RatioList[ListCounter].Numerator:2,'/',
                     RatioList[ListCounter].Denominator:2,'  ');
             end;

           until (RatioInput=cancelled) or (RatioInput=ok) or TimerExpired(_Timer);

           if TimerExpired(_Timer) then RatioInput:=cancelled;
         end; {for ChopperNo:=1 to NoOfChoppers}


       end;

end;

{............................................................................}

procedure transmit_speed_ratio(Speed:real; RatioWord : RatioArrayType);

var i : byte;
    newcoincidencegate : word;
    oldspeed, newspeed : real;

begin
  textattr:=lightgray+16*blue;
  for i:=21 to 24 do begin gotoxy(1,i); clreol; end;

  gotoxy(17,21); textattr:=black+16*cyan;
  write(' sending speed and ratios to controllers ... ');

  {transmission of the reference speed...}
  {... to the reference chopper}
  send2RS232(ReferenceNo,idref_refspeed,round(Speed),Reference.AproStatus);

  {... to the real choppers}
  for i:=1 to NoOfChoppers do
  with chopper[i] do
  if online then
  begin
    send2RS232(i,id_refspeed,round(Speed),AproStatus);
    outagecounter.released:=false;
  end;

  {transmission of ratios to real choppers}
  for i:=1 to NoOfChoppers do
  with chopper[i] do
  if online then send2RS232(i,id_ratio,RatioWord[i],AproStatus);

  {adjust the gatewidth of the coincidence counter: the former gate width }
  {given in degrees shall be kept also for the new speed                  }

  oldspeed:=chopper[reference.leadingchopper].nomspeed;
  newspeed:=round(speed)*ratio2real(ratioword[reference.leadingchopper]);

  if newspeed > 0.0 then
  begin
    {new gate [tics] = old gate * oldspeed / newspeed}
    NewCoincidenceGate:=round(1.0*reference.gatewidth*oldspeed/newspeed);
    {send gate to coincidence counter of reference electronics}
    Send2RS232(ReferenceNo,idref_cgate,NewCoincidenceGate,Reference.AproStatus);
  end;

end;

{............................................................................}


begin {proc set_speed}

  {initialize timer}
  _Timer := 4;
  NewTimerSecs(_Timer,InputPeriod);


  {setting the new reference speed to speed of virtual chopper}
  with reference do
  if  (refspeed>=minspeed)
  and (refspeed<=maxspeed)
  then NewRefSpeed:=refspeed
  else NewRefSpeed:=minspeed;

  {input of a new reference speed}
  InputOfRefSpeed(InputStatus);

  if InputStatus=ok then
  begin
    {input of new ratios}
    InputOfRatios(InputStatus);
    if InputStatus=ok then
    {transmit speeds and ratios to reference and chopper controllers}
    begin
      transmit_speed_ratio(NewRefSpeed,NewRatioArray);
      reset_outage2(13,23);
    end;
  end;

  DisplayDefaultScreen;

end; {set_speed}

{----------------------------------------------------------------------------}

procedure inputmode(title,subtitle:string; var inputstatus:inputtype; var input_in_deg:boolean);

var k      : byte;
    ch     : char;
    _timer : integer;

begin
  MenuScreen(title);

  textattr:=LightGray+16*Blue;
  gotoxy(25,22);  write(chr(16),' use ',chr(24),chr(25),' or space bar to place cursor ');
  gotoxy(25,24);  write(chr(16),' and return key to continue        ');
  textattr:=Yellow+16*Blue;
  gotoxy(28, 8);  write(subtitle);

  k:=0;
  inputstatus :=inprogress;
  _Timer := 4;
  NewTimerSecs(_Timer,InputPeriod);

  repeat
    textattr:=Blue+16*Cyan;
    gotoxy(32,11);  write('    degrees     ',chr(16),' ');
    gotoxy(32,12);  write('  microseconds  ',chr(16),' ');

    textattr:=Black+16*LightCyan;
    gotoxy(32,11+k);
    case k of
         0 : write('    degrees     ',chr(16),' ');
         1 : write('  microseconds  ',chr(16),' ');
    end;

    repeat until keypressed or TimerExpired(_Timer);

    if keypressed then
    begin
      ch:=readkey;
      case ord(ch) of
        27 : inputstatus:=cancelled;       {esc key}
        13 : inputstatus:=ok;              {carriage return}
        32 : if k=0 then k:=1 else k:=0;   {space bar}
         0 : begin
               ch:=readkey;
               if ord(ch) in [72,75,77,80]
               then if k=0 then k:=1 else k:=0;   { arrow keys}
             end;
      end;
    end;
  until (inputstatus=ok) or (inputstatus=cancelled) or TimerExpired(_timer);

  if TimerExpired(_timer) then inputstatus:=cancelled;

  if k=0 then input_in_deg:=true else input_in_deg:=false;

end; {procedure inputmode}

{----------------------------------------------------------------------------}

procedure set_phase;
{ modifies chopper phases; the operator is prompted to type in new chopper }
{ phases in degrees; at the given nominal chopper speeds, the phase angles }
{ correspond to certain time periods; these periods will be converted to   }
{ numbers of quartz period cycles and transmitted to the ÊControlwlers;     }
{ since these numbers may exceed word format (>65535), they will be split  }
{ into a highword and a lowword and transmitted to the ÊCs seperately      }

var
  i,ChopperNo    : integer;
  ch             : char;
  _string        : string;
  new_input,new_deg,new_us  : real;
  errorcode      : integer;
  _Input         : inputtype;
  _Timer         : integer;

  PhaseHW,PhaseLW: array[1..NoOfChoppers] of word;
  no_input       : array[1..NoOfChoppers] of boolean;

  input_in_deg   : boolean;

  k : byte;



begin
  {select input in degrees or microseconds}
  InputMode('Input of Nominal Chopper Phases','Input of Chopper Phases in',_input,input_in_deg);


  if _input=ok then
  begin {with input of new phases}
    _Timer := 4;
    NewTimerSecs(_Timer,InputPeriod);

    MenuScreen('Input of Nominal Chopper Phases');

    TextAttr:=LightGray+16*Blue;
    gotoxy(11, 3);  write('present phases are set to');
    gotoxy(25,24);  write(chr(16),' hit <CR> to keep present phase');

    TextAttr:=Yellow+16*Blue;
    gotoxy(41, 3);  write('please enter new phase values');


    for ChopperNo:=1 to NoOfChoppers do
    with Chopper[ChopperNo] do
    if online then
    begin
      PhaseHW[ChopperNo]:=NomPhase.HW;
      PhaseLW[ChopperNo]:=NomPhase.LW;
    end;

    TextAttr:=black+16*cyan;
    for ChopperNo:=1 to NoOfChoppers do
    with Chopper[ChopperNo] do
    begin
      gotoposition(1,ChopperNo);
      write(name:2,': ');
      if online then
      begin
        if input_in_deg
        then write(inttics2degree(PhaseHW[ChopperNo],PhaseLW[ChopperNo],NomSpeed):10:3,'¯   ')
        else write(inttics2us    (PhaseHW[ChopperNo],PhaseLW[ChopperNo])         :10:3,' us ');
      end
      else write('offline':10,'    ');
    end;

    _string:= '';
    _input :=inprogress;

    for chopperno:=1 to NoOfChoppers do no_input[chopperno]:=false;

    {search for the first online chopper}
    ChopperNo := 0;
    repeat ChopperNo:=ChopperNo+1
    until  Chopper[ChopperNo].online or (ChopperNo>NoOfChoppers);


    repeat

      with chopper[chopperno] do
      begin
        textattr:=lightgray+16*blue;
        gotoxy(41,17);
        write('chopper ',name,' ');
        textattr:=black+16*lightgray;
        if input_in_deg
        then begin
               gotoxy(41,18); write('min phase  : ',minphase:6:2,'¯   ');
               gotoxy(41,19); write('max phase  : ',maxphase:6:2,'¯   ');
               gotoxy(41,20); write('resolution : ',inttics2degree(0,1,nomspeed):8:4,'¯ ');
             end
        else begin
               gotoxy(41,18); write('min phase  : ',degree2seconds(minphase,nomspeed)*1e6:10:3,' us ');
               gotoxy(41,19); write('max phase  : ',degree2seconds(maxphase,nomspeed)*1e6:10:3,' us ');
               gotoxy(41,20); write('resolution : ',inttics2us(0,1):10:3,' us ');
             end;

        gotoposition(2,ChopperNo);
        textattr:=black+16*lightcyan;
        write(Name:2,': ',_string:10,'    '); gotoxy(wherex-4,wherey);
      end;

      repeat until keypressed or TimerExpired(_Timer);

      if keypressed then
      begin
        ch:=readkey;
        case ord(ch) of
          46,48..57 : _string:=_string+ch;                          {0..9 or .}
                  8 : _string:=copy(_string,1,length(_string)-1);   {backspace}
                 27 : _input:=cancelled;                            {esc key}
                 13 : begin                                         {carriage return}
                        if length(_string)=0                        {no input}
                        then begin
                               textattr:=black+16*cyan;
                               gotoposition(2,ChopperNo);
                               write(chopper[chopperno].name:2,':   no input    ');
                               no_input[ChopperNo]:=true;
                               repeat ChopperNo:=ChopperNo+1
                               until  Chopper[ChopperNo].online or (ChopperNo>NoOfChoppers);
                               if ChopperNo>NoOfChoppers then _input:=ok;
                             end
                        else begin                                  {evaluation of string}
                         {$V-} val(_string,new_input,errorcode); {$V+}

                               if errorcode=0 then
                               begin

                                 if input_in_deg
                                 then begin
                                        new_deg :=new_input;
                                        new_us  :=1e6*degree2seconds(new_input,Chopper[ChopperNo].nomspeed);
                                      end
                                 else begin
                                        new_deg :=seconds2degree(new_input/1e6,Chopper[ChopperNo].nomspeed);
                                        new_us  :=new_input;
                                      end;

                                 if  (new_deg >= MinPhase)
                                 and (new_deg <= MaxPhase)
                                 then begin
                                        if input_in_deg
                                        then
                                        degree2phasedata(new_deg,
                                                         Chopper[ChopperNo].nomspeed,
                                                         PhaseHW[ChopperNo],
                                                         PhaseLW[ChopperNo])
                                        else
                                        us2phasedata(new_us,
                                                         PhaseHW[ChopperNo],
                                                         PhaseLW[ChopperNo]);

                                        gotoposition(2,chopperno);
                                        textattr:=black+16*cyan;
                                        if input_in_deg
                                        then write(Chopper[ChopperNo].Name:2,': ',new_deg:10:3,chr(248),'   ')
                                        else write(Chopper[ChopperNo].Name:2,': ',new_us :10:3,' us ');
                                        repeat ChopperNo:=ChopperNo+1
                                        until  Chopper[ChopperNo].online or (ChopperNo>NoOfChoppers);
                                        if ChopperNo>NoOfChoppers
                                        then _input:=ok;
                                      end;
                               end;
                             end;

                        _string:='';
                      end;
        end;  {case of ord(ch)}
      end;  {if keypressed}

    until (_input=ok) or (_input=cancelled) or TimerExpired(_Timer);


    if _input=ok then
    begin

      for ChopperNo:=1 to NoOfChoppers do
      with Chopper[ChopperNo] do
      if online and (no_input[chopperno]=false) then
      begin
        Send2RS232(ChopperNo,id_nomphsLW,PhaseLW[ChopperNo],AproStatus);   {lowword}
        OutageCounter.released:=false;                                                 {reset outage-flag}
      end;

      for ChopperNo:=1 to NoOfChoppers do
      with Chopper[ChopperNo] do
      if online and (no_input[chopperno]=false) then
      Send2RS232(ChopperNo,id_nomphsHW,PhaseHW[ChopperNo],AproStatus);   {highword}

      delete_line(17,25,blue);
      reset_outage2(18,20);
    end;

  end; {input of chopper phases}


  DisplayDefaultScreen;             {rebuilds screen}

end; {set_phase}

{----------------------------------------------------------------------------}

procedure set_gate;
{ modifies chopper phases; the operator is prompted to type in new chopper }
{ phases in degrees; at the given nominal chopper speeds, the phase angles }
{ correspond to certain time periods; these periods will be converted to   }
{ numbers of quartz period cycles and transmitted to the ÊControlwlers;     }
{ since these numbers may exceed word format (>65535), they will be split  }
{ into a highword and a lowword and transmitted to the ÊCs seperately      }

var
  i,ChopperNo    : integer;
  ch             : char;
  _string        : string;
  new_input,new_deg,new_us  : real;
  errorcode      : integer;
  _Input         : inputtype;
  _Timer         : integer;

  new_gate         : array[1..NoOfChoppers] of word;
  no_input,_online : array[1..NoOfChoppers] of boolean;


  input_in_deg   : boolean;

  k : byte;

  HighWord       : word; {dummy variable}

begin

  for i:=1 to NoOfChoppers do
  with chopper[i] do
  if online then _online[i]:=true
            else _online[i]:=false;

  InputMode('Input of Gate Widths','Input of Gate Widths in',_input,input_in_deg);


  {input of new phases}

  if _input=ok then
  begin
    _Timer := 4;
    NewTimerSecs(_Timer,InputPeriod);

    MenuScreen('Input of Gate Widths');

    TextAttr:=LightGray+16*Blue;
    gotoxy( 4, 3);  write('present chopper gates are set to');
    gotoxy(20,25);  write(chr(16),' hit <CR> to keep present gate width');


    TextAttr:=Yellow+16*Blue;
    gotoxy(41, 3);  write('please enter new gate values');

    {save old gata data to var new_gate}
    for ChopperNo:=1 to NoOfChoppers do
    with Chopper[ChopperNo] do
    if _online[chopperno] then New_Gate[ChopperNo]:=GateWidth;

    {output of old gate data}
    TextAttr:=black+16*cyan;
    for ChopperNo:=1 to NoOfChoppers do
    with Chopper[ChopperNo] do
    begin
      gotoposition(1,ChopperNo);
      write(name:2,': ');
      if _online[chopperno] then
      begin
        if input_in_deg
        then write(inttics2degree(0,New_Gate[ChopperNo],nomspeed):10:3,'¯   ')
        else write(inttics2us    (0,New_Gate[ChopperNo])         :10:3,' us ');
      end
      else write('offline':10,'    ');
    end;


    _string:= '';
    _input :=inprogress;

    for chopperno:=1 to NoOfChoppers do no_input[chopperno]:=false;

    {search for the first online chopper}
    ChopperNo := 0;
    repeat ChopperNo:=ChopperNo+1
    until  Chopper[ChopperNo].online or (ChopperNo=NoOfChoppers);


    repeat

      {display upper, lower limit and resolution ...}

      {... for the choppers}
      if chopperno<=NoOfChoppers then
      with chopper[chopperno] do
      begin
        textattr:=lightgray+16*blue;
        gotoxy(41,20);
        write('chopper ',name);
        textattr:=black+16*lightgray;
        if input_in_deg
        then begin
               gotoxy(41,21); write('min gate   : ',mingate:6:2,'¯   ');
               gotoxy(41,22); write('max gate   : ',maxgate:6:2,'¯   ');
               gotoxy(41,23); write('resolution : ',inttics2degree(0,1,nomspeed):8:4,'¯ ');
             end
        else begin
               gotoxy(41,21); write('min gate   : ',degree2seconds(mingate,nomspeed)*1e6:10:3,' us ');
               gotoxy(41,22); write('max gate   : ',degree2seconds(maxgate,nomspeed)*1e6:10:3,' us ');
               gotoxy(41,23); write('resolution : ',inttics2us(0,1):10:3,' us ');
             end;

        gotoposition(2,ChopperNo);
        textattr:=black+16*lightcyan;
        write(Name:2,': ',_string:10,'    ');
        gotoxy(wherex-5,wherey);
      end;


      repeat until keypressed or TimerExpired(_Timer);

      if keypressed then
      begin
        ch:=readkey;
        case ord(ch) of
          46,48..57 : _string:=_string+ch;                          {0..9 or .}
                  8 : _string:=copy(_string,1,length(_string)-1);   {backspace}
                 27 : _input:=cancelled;                            {esc key}
                 13 : begin                                         {carriage return}
                        if length(_string)=0                        {no input}
                        then begin
                               textattr:=black+16*cyan;
                               gotoposition(2,ChopperNo);
                               write(chopper[chopperno].name:2,':   no input    ');
                               no_input[ChopperNo]:=true;

                               repeat ChopperNo:=ChopperNo+1
                               until  _online[chopperno] or (ChopperNo>NoOfChoppers);
                               if ChopperNo>NoOfChoppers then _input:=ok;
                             end
                        else begin                                  {evaluation of string}
                         {$V-} val(_string,new_input,errorcode); {$V+}

                               if errorcode=0 then
                               begin

                                 if input_in_deg
                                 then begin
                                        new_deg :=new_input;
                                        new_us  :=1e6*degree2seconds
                                                  (new_input,Chopper[ChopperNo].nomspeed);
                                      end
                                 else begin
                                        new_deg :=seconds2degree
                                                 (new_input/1e6,Chopper[ChopperNo].nomspeed);
                                        new_us  :=new_input;
                                      end;

                                 if  (new_deg >= MinGate)
                                 and (new_deg <= MaxGate)
                                 then begin
                                        if input_in_deg
                                        then  degree2phasedata(new_deg,
                                                         Chopper[ChopperNo]     .nomspeed,
                                                         HighWord,
                                                         New_Gate[ChopperNo])
                                        else  us2phasedata(new_us,
                                                           HighWord,
                                                           New_Gate[ChopperNo]);
                                        gotoposition(2,ChopperNo);
                                        textattr:=black+16*cyan;

                                        if input_in_deg
                                        then write(Chopper[ChopperNo].Name:2,': ',new_deg:10:3,chr(248),'   ')
                                        else write(Chopper[ChopperNo].Name:2,': ',new_us :10:3,' us ');

                                        repeat ChopperNo:=ChopperNo+1
                                        until  _online[chopperno] or (ChopperNo>NoOfChoppers+1);

                                        if ChopperNo>NoOfChoppers
                                        then _input:=ok;
                                      end;
                               end;
                             end;

                        _string:='';
                      end;
        end;  {case of ord(ch)}
      end;  {if keypressed}

    until (_input=ok) or (_input=cancelled) or TimerExpired(_Timer);



    if _input=ok then
    begin

      for ChopperNo:=1 to NoOfChoppers do
      with Chopper[ChopperNo] do
      if online and (no_input[chopperno]=false) then
      begin
        Send2RS232(ChopperNo,id_gate,New_Gate[ChopperNo],AproStatus);
        OutageCounter.released:=false;                                                 {reset outage-flag}
      end;


      delete_line(20,25,blue);
      reset_outage2(18,23);
    end;

  end; {input of gate widths}


  DisplayDefaultScreen;             {rebuilds screen}

end; {set_gate}


{----------------------------------------------------------------------------}

procedure reset_outage;
{resets outage counter to zero}

const  line    : array [1..7] of byte = (5,6,8,10,11,13,14);


var
  i            : integer;
  ch           : char;
  _timer       : integer;
  reset_counter: boolean;

begin

  MenuScreen('Reset of Ingate and Outgate Counters');

  TextAttr:=LightGray+16*Blue;
  writeline(21);
  gotoxy (2,22); write('  please note:');
  gotoxy (2,23); write('- outage = 100 * outgate / (ingate+outgate)');
  gotoxy (2,24); write('- ingate and outgate counters operable when chopper at nominal speed');

  gotoxy(25, 3);  write('ingate    outgate      outage [%]');

  for i:=1 to NoOfChoppers do
  begin
    gotoxy(16,line[i]);
    write(Chopper[i].Name:5);
  end;

  for i:=1 to NoOfChoppers do
  with chopper[i] do
  begin
    gotoxy(23,line[i]);
    if online
    then begin
           TextAttr:=black+16*cyan;
           with OutageCounter do
           begin
             write(InGate:8:0,Outgate:11:0);
             if (InGate+Outgate)>0 then write(100.0*Outgate/(InGate+Outgate):12:3,'    ')
                                   else write(0.0:12:3,'    ');
           end;
         end
    else begin
           TextAttr:=lightgray+16*blue;
           write(' offline ');
         end;
  end;


  ch:=' ';
  _Timer := 4;
  NewTimerSecs(_Timer,InputPeriod);

  TextAttr:=yellow+16*blue;;
  gotoxy(10,17); write('do you want to reset ingate and outgate counters [y/n] : ');

  repeat until keypressed or TimerExpired(_Timer);

  if keypressed then
  begin
    ch:=readkey;
    if upcase(ch)='Y' then OutageCounters2zero;
  end;

  DisplayDefaultScreen;             {rebuilds screen}

end; {reset_outage}

{----------------------------------------------------------------------------}

procedure transmit_command;
{ switches on/off drives and bearings, does ÊC resets and releases emergency }
{ rundown by transmitting a new command to the Ê-Controller}

const NoOfCommands=6;   {6 different commands, note constants com_...}

var
  _input             : inputtype;
  NoOfOnlineChoppers : byte;       {number of online choppers}
  i,j,k,l            : byte;       {various counters}
  xpos,ypos          : byte;
  ch                 : char;
  _timer             : integer;
  rad,code           : integer;

  choppernumber : array[1..NoOfChoppers]  of byte;
  col           : array[1..NoOfChoppers] of byte;   {array of columns}
  row           : array[1..NoOfCommands] of byte;   {array of rows}
  CommandSent   : array[1..NoOfChoppers,1..NoOfCommands] of boolean; {set true when command has been transmitted to ÊC}


{----------------------------------------------}

procedure display_message(line1,line2 : string;mycolor,mybackground:word);
{displays notes and warnings}
begin
  TextAttr:=mycolor+16*mybackground;
  gotoxy(16,18);    write(line1);
  gotoxy(16,19);    write(line2);
  gotoxy(wherex-1,wherey);
end; {proc display_message}

{----------------------------------------------}

procedure delete_message;
{removes notes and warnings}
begin
  TextAttr:=yellow+16*blue;
  gotoxy(1,18); clreol;
  gotoxy(1,19); clreol;
  TextAttr:=white+16*lightgray;
end; {proc delete_message}

{----------------------------------------------}

function OK_DCon(status:word):boolean;
{ok=true if DC circuit is switched on}
var ch:char;
begin
  if (status and stat_DCon) <> stat_DCon
  then                              {DC Voltage OFF}
  begin
    OK_DCon:=false;
    display_message(' please note: DC supply voltage is switched off    ',
                    ' do you still want to switch on the Drive (Y/N):   ',
                    white,red);
    gotoxy(wherex-1,wherey);
    repeat until keypressed or TimerExpired(_Timer);
    delete_message;
    if keypressed then
    begin
      ch:=readkey;
      if upcase(ch)='Y' then OK_DCon:=true   {answer is yes}
    end;
  end
  else OK_DCon:=true;
end;{func check_DCcircuit}

{----------------------------------------------}

function OK_DriveOff(speed:word):boolean;
{ok=true if chopperspeed is less than mbspeed}
var ch:char;
begin
  if Speed > mbspeed then
  begin
    OK_DriveOff:=false;
    display_message(' WARNING : chopper rotates at high speed             ',
                    ' do you really want to switch off the Drive (Y/N):   ',
                    white,red);
    gotoxy(wherex-1,wherey);
    repeat until keypressed or TimerExpired(_Timer);
    delete_message;
    if keypressed then
    begin
      ch:=readkey;
      if upcase(ch)='Y' then OK_DriveOff:=true   {answer is yes}
    end;
  end
  else OK_DriveOff:=true;
end;

{----------------------------------------------}

function OK_MBoff(speed:word):boolean;
{ok=true if chopperspeed is less than mbspeed}
var ch:char;
begin
  if Speed > mbspeed then
  begin
    OK_MBoff:=false;
    display_message('   command ignored, chopper speed too high !   ',
                    '        -  hit any key to continue -           ',
                    white,red);

    repeat until keypressed or TimerExpired(_Timer);
    delete_message;
    if keypressed then ch:=readkey;
  end
  else OK_MBoff:=true;

end; {func check_MB}

{----------------------------------------------}


begin  {with procedure transmit command}


  {columns (for the choppers) and rows (for the commands)}

  col[1]:=39;  col[2]:=43;  col[3]:=50;  col[4]:=57;
  col[5]:=61;  col[6]:=68;  col[7]:=72;

  row[1]:= 5;  row[2]:= 6;  row[3]:= 8;  row[4]:= 9;
  row[5]:=11;  row[6]:=13;


  {text output}
  MenuScreen('Sending Commands to Chopper Controllers');

  TextAttr:=Blue+16*Cyan;
  gotoxy(5,row[1]);  write(' run up to nominal speed     ');
  gotoxy(5,row[2]);  write(' slow down to zero           ');
  gotoxy(5,row[3]);  write(' switch magnetic bearing ON  ');
  gotoxy(5,row[4]);  write(' switch magnetic bearing OFF ');
  gotoxy(5,row[5]);  write(' switch drive OFF            ');
  gotoxy(5,row[6]);  write(' return to program           ');

  TextAttr:=LightGray+16*Blue;
  gotoxy(22,22);       write(chr(16),'   use ',chr(24),chr(26),chr(25),chr(27),' to place the cursor and');
  gotoxy(22,23);       write(chr(16),'   return-key to carry out command');
  gotoxy(5,row[1]-2);  write('command');

  {display names of all choppers (lightgray)}
  for i:=1 to NoOfChoppers do
  begin
    gotoxy(col[i]-1,row[1]-2);
    write(Chopper[i].Name:3);
  end;

  {display entire cursor array (darkgray)}
  TextAttr:=yellow+16*darkgray;
  for i:=1 to NoOfChoppers do
  for j:=1 to NoOfCommands do
  begin
    gotoxy(col[i],row[j]);
    write('   ')
  end;


  {reset the array 'command has been sent': CommandSent}
  for i:=1 to NoOfChoppers  do
  for j:=1 to NoOfCommands do  CommandSent[i,j]:=false; {no command sent}


  {determine the Number of online choppers and}
  {rearrange the numbering of choppers, i.e. ignore the offline choppers}
  NoOfOnlineChoppers:=0;
  for i:=1 to NoOfChoppers do choppernumber[i]:=0;

  for i:=1 to NoOfChoppers do
  if chopper[i].online then
  begin
    NoOfOnlineChoppers:=NoOfOnlineChoppers+1;
    choppernumber[NoOfOnlineChoppers]:=i;
  end;

  if NoOfOnlineChoppers>0 then _input:=inprogress else _input:=cancelled;



  {position of cursor at the beginning}
  xpos:=1;             {sets cursor to first online chopper}
  ypos:=NoOfCommands;  {sets cursor to 'return to program'}


  {reset input-character and timer}
  ch:=' ';
  _Timer := 4;
  NewTimerSecs(_Timer,InputPeriod);



  {the 'input'-loop}

  repeat

    {display the command array of all online(!) choppers in lightgray and }
    {add an 'X' if the command has been sent already }
    TextAttr:=black+16*lightgray;
    for k:=1 to NoOfOnlineChoppers do
    for l:=1 to NoOfCommands-1 do
    begin
      gotoxy(col[choppernumber[k]],row[l]);
      if CommandSent[k,l] then write(' X ')
                          else write('   ');
    end;

    {display 'return to program' button}
    gotoxy(col[1],row[NoOfCommands]);
    write('                                    ');

    {gotoxy(30,17); write('xpos:',xpos,'  ypos:',ypos,'  chopper ',choppernumber[xpos],'':9);}


    {display actual cursor position in magenta}
    TextAttr:=white+16*magenta;
    if ypos=NoOfCommands  {if cursor is at 'return to program'}
    then begin
           gotoxy(col[1],row[ypos]);
           write('                                    ');
         end
    else begin            {if cursor is placed on a command}
           gotoxy(col[choppernumber[xpos]],row[ypos]);
           if CommandSent[xpos,ypos] then write (' X ') else write('   ');
         end;


    {place the blinking '_'}
    gotoxy(col[choppernumber[xpos]]+1,row[ypos]);


    {wait for a keystroke}
    repeat until keypressed or TimerExpired(_Timer);

    {evaluate the key which has been actuated}
    if keypressed then
    with chopper[choppernumber[xpos]] do
    begin
      ch:=readkey;
      case ord(ch) of
         0 : begin                       {control-characters}
               ch:=readkey;
               case ord(ch) of
                 72    : {up-arrow  : goto command above}
                         if ypos>1            then ypos:=ypos-1;
                 80    : {down-arrow: goto command below}
                         if ypos<NoOfCommands then ypos:=ypos+1;
                 77    : {right arrow: goto next online chopper to the right}
                         if xpos<NoOfChoppers then
                         begin if choppernumber[xpos+1]>0 then xpos:=xpos+1; end;
                 75    : {left arrow : goto next online chopper to the left}
                         if xpos>1 then
                         begin if choppernumber[xpos-1]>0 then xpos:=xpos-1; end;
               end;
             end;

    49..55 : {input of radialsensor  ???????}
             begin
               val(ch,rad,code);
               if code=0
               then Send2RS232(ReferenceNo,idref_radsensor,rad-1,AproStatus);
             end;

        27 : _input:=cancelled;          {esc key}

        13 : begin                       {carriage return: sent the command to the chopper}
               case ypos of              {ypos determines the actual command}

                    {switch drive on / run up to nomspeed / clockwise}
                  1:begin
                      if OK_DCon(status) then
                      begin
                        send2RS232(choppernumber[xpos],id_command,com_RunModeCW,AproStatus);
                        CommandSent[xpos,ypos]:=true;
                      end;
                    end;

                    {switch drive on / slow down / stop in open position}
                  2:begin
                      if OK_DCon(status) then
                      begin
                        send2RS232(choppernumber[xpos],id_command,com_Stop,AproStatus);
                        CommandSent[xpos,ypos]:=true;
                      end;
                    end;

                    {switch magnetic bearing on}
                  3:begin
                      send2RS232(choppernumber[xpos],id_command,com_MBon,AproStatus);
                      CommandSent[xpos,ypos]:=true;
                    end;

                    {switch magnetic bearing off}
                  4:begin
                      if OK_MBoff(actspeed) then
                      begin
                        send2RS232(choppernumber[xpos],id_command,com_MBoff,AproStatus);
                        CommandSent[xpos,ypos]:=true;
                      end;
                    end;

                    {switch drive off / idle mode}
                  5:begin
                      if OK_DriveOFF(actspeed) then
                      begin
                        send2RS232(choppernumber[xpos],id_command,com_DriveOff,AproStatus);
                        CommandSent[xpos,ypos]:=true;
                      end;
                    end;

                  6:_input:=ok;   {return to program}
               end; {case newcommand[ypos] of ..}

             end; {ord(ch) = 13 == carriage return}

      end; {case ord(ch) of 0 or 27 or 13 }

    end;  {with chopper[choppernumber[xpos]] do ..}

  {gotoxy(2,24); write('  x_pos:',xpos,'  chopper:',choppernumber[xpos],
                         '  y-pos:',ypos,'   befehl:',newcommand[ypos]);}

  until (_input=ok) or (_input=cancelled) or TimerExpired(_Timer);


  DisplayDefaultScreen;

end; {proc transmit_command}

{----------------------------------------------------------------------------}

procedure display_ChopperStatus;
{displays the decoded, complete system status on screen}

var
  _timer : integer;
  ch     : char;
  i      : byte;

begin
  _Timer := 4;
  NewTimerSecs(_Timer,InputPeriod);
  MenuScreen('Status of '+instrument+' Chopper Electronics');
  TextAttr:=lightgray+16*Blue;

  gotoxy(1, 4);  write(                '':4,' chopper                   ');
  writeline(5);
  gotoxy(1, 7);  write(stat_uCok         :4,' ÊC program runs          : ');
  gotoxy(1, 8);  write(stat_nomspeed     :4,' chopper at nominal speed : ');
  gotoxy(1, 9);  write(stat_gate         :4,' phase within gate window : ');
  gotoxy(1,10);  write(stat_MBon         :4,' magnetic bearing         : ');
  gotoxy(1,11);  write(stat_DCon         :4,' DC supply voltage        : ');
  gotoxy(1,12);  write(stat_DriveON      :4,' drive generator          : ');
  gotoxy(1,13);  write(stat_DCMode       :4,' drive generator mode     : ');
  gotoxy(1,14);  write(stat_DCMode*2     :4,' not used                   ');
  gotoxy(1,15);  write(stat_statpos      :4,' stationary positioning   : ');
  gotoxy(1,16);  write(stat_statpos*2    :4,' not used                   ');
  gotoxy(1,17);  write(stat_speedoverflow:4,' speed limit exceeded     : ');
  gotoxy(1,18);  write(stat_bearingfailed:4,' bearing failed at speed  : ');
  gotoxy(1,19);  write(stat_azvoverflow  :4,' AZV limit exceeded       : ');

  writeline(21);

  gotoxy(1,22);  write(                '':4,' status code              : ');

  display_return2program;

  for i:=1 to NoOfChoppers do
  with Chopper[i] do
  if online then
  begin
    TextAttr:=LightGray+16*Blue;

    gotoxy(26+7*i, 4); write(Name:5);

    gotoxy(26+7*i,22); write(status:5);

    gotoxy(26+7*i, 7);
    if (status and  stat_uCok)     = stat_uCok     then writedark(' YES ') else writebright('  NO ');

    gotoxy(26+7*i, 8);
    if (status and  stat_nomspeed) = stat_nomspeed then writedark(' YES ') else writebright('  NO ');

    gotoxy(26+7*i, 9);
    if (status and  stat_gate)     = stat_gate     then writedark(' YES ') else writebright('  NO ');

    gotoxy(26+7*i,10);
    if (status and  stat_MBon)     = stat_MBon     then writedark('  ON ')  else writebright(' OFF ');

    gotoxy(26+7*i,11);
    if (status and stat_DCon)      = stat_DCon     then writedark('  ON ')  else writebright(' OFF ');

    gotoxy(26+7*i,12);
    if (status and stat_DriveON)   = stat_DriveON  then writedark('  ON ')  else writebright(' OFF ');

    TextAttr:=black+16*lightgray;
    gotoxy(26+7*i,13);
    if (status and stat_DCMode)  = stat_DCMode then write('  DC ') else write('  AC ');

    gotoxy(26+7*i,15);
    if (status and  stat_statpos)= stat_statpos then writebright(' YES ') else writedark('  NO ');

    gotoxy(26+7*i,17);
    if (status and  stat_speedoverflow)= stat_speedoverflow then writebright(' YES ') else writedark('  NO ');

    gotoxy(26+7*i,18);
    if (status and  stat_bearingfailed)= stat_bearingfailed then writebright(' YES ') else writedark('  NO ');

    gotoxy(26+7*i,19);
    if (status and  stat_AZVoverflow)= stat_AZVoverflow then writebright(' YES ') else writedark('  NO ');

  end
  else
  begin
    TextAttr:=LightGray+16*Blue;
    gotoxy(26+7*i, 4); write(Name:5);
  end;  {with chopper}


  repeat until keypressed or TimerExpired(_Timer);

  if keypressed then ch:=readkey;

  DisplayDefaultScreen;

end; {proc display_ChopperStatus}

{----------------------------------------------------------------------------}

procedure display_AProStatus;
{displays the status of the serial PC ports: error codes}
{and descriptions are generated by Async Professional}
{thoroughly revised Jun 2004}

var
  _Timer  : integer;
  ch      : char;
  i,j     : byte;
  ErrCode : array[0..2*NoOfChoppers+3] of word; {reference+chopper+host}
  double  : boolean;

begin
  {reset all Errorcodes to zero}
  for i:=0 to 2*NoOfChoppers+3 do ErrCode[i]:=0;

  _Timer := 4;
  NewTimerSecs(_Timer,InputPeriod);
  MenuScreen('Status of serial PC interface');

  display_return2program;

  TextAttr:=black+16*cyan;

  gotoxy(1,3); clreol; write('status after':50,'number of chars in':24);
  gotoxy(1,4); clreol; write('device':7,'online':8,'port':7,'baudrate':9,'put':10,'get':10,'in buffer':14,'out buffer':14);

  TextAttr:=lightgray+16*Blue;

  {reference electronics : output of device, port, ...}
  with reference do
  begin
    gotoxy(1,5); write(name:7);
    if online then
    with AproStatus do
    begin
      write('yes':8,comnamechopper:13,
                    BaudRate2Chopper: 9,
                    Putstatus       :10,
                    Getstatus       :10,
                    InBufferUsed    : 8,'[',insize ,']',
                    OutBufferUsed   : 8,'[',outsize,']');  {korr. in V5}
      ErrCode[0             ]:=PutStatus;
      ErrCode[NoOfChoppers+1]:=GetStatus;
    end
    else write('no':8);
    clreol;
  end;

  {Choppers: output of device, port, ...}
  for i:=1 to NoOfChoppers do
  with chopper[i] do
  begin
    gotoxy(1,5+i); write(name:7);
    if online then
    with AproStatus do
    begin
      write('yes':8,comnamechopper:13,
                    Baudrate2Chopper: 9,
                    Putstatus       :10,
                    Getstatus       :10,
                    InBufferUsed    : 8,'[',insize ,']',
                    OutBufferUsed   : 8,'[',outsize,']');  {korr. in V5}
      ErrCode[i               ]:=PutStatus;
      ErrCode[i+NoOfChoppers+1]:=GetStatus;
    end
    else write('no':8);
    clreol;
  end;

  {Host: output of device, port, ...}
  with host do
  begin
    gotoxy(1,6+NoOfChoppers); write(name:7);
    if online then
    with AproStatus do
    begin
      write('yes':8,comnamehost:13,
                    Baudrate2Host : 9,
                    putstatus     :10,
                    getstatus     :10,
                    InBufferUsed  : 8,'[',insize ,']',
                    OutBufferUsed : 8,'[',outsize,']');    {korr. in V5}
      ErrCode[2*NoOfChoppers+ 2]:=PutStatus;
      ErrCode[2*NoOfChoppers+ 3]:=GetStatus;
    end
    else write('no':8);
    clreol;
  end;


  {displaying the errorcodes (each errorcode only once) }

  TextAttr:=lightgray+16*Blue;

  gotoxy(1,23);
  write(ErrCode[0]:7,' = ',statusstr(ErrCode[0]));

  for i:=1 to 2*NoOfChoppers+3 do
  begin
    double :=false;
    for j:=i-1 downto 0 do if ErrCode[i]=ErrCode[j] then double:=true;
    if not double then begin
                         gotoxy(1,wherey-1);
                         write(ErrCode[i]:7,' = ');
                         if ErrCode[i]=777
                         then write('no chars in buffer')
                         else write(statusstr(ErrCode[i]));
                       end;
  end;

  gotoxy(3,wherey-1); write('meaning of status codes:');
  writeline(wherey-1);

  {waiting...}
  repeat until keypressed or TimerExpired(_Timer);
  if keypressed then ch:=readkey;

  DisplayDefaultScreen;

end; {proc display_AsyncStatus}

{----------------------------------------------------------------------------}

procedure display_chopperInterface(ChopperNo:byte);
{displays error messages with respect to the serial interface}

begin
  gotoxy(column[ChopperNo]+1,line_interface);

  with Chopper[ChopperNo] do
  if (AproStatus.putstatus+AproStatus.getstatus=0)       {interface OK}
  then begin
         textattr:=white+16*green;
         write('ok  ':len-1);
       end
  else begin                          {interface error!}
         textattr:=white+16*red;
         if AproStatus.putstatus <>0
         then write(AproStatus.putstatus:len-2,' ')
         else write(AproStatus.getstatus:len-2,' ');
       end;

end;

{----------------------------------------------------------------------------}

procedure set_statisticsperiod;
{ modifies time interval between successive      }
{ statistical evaluations of phase distributions }

const
  mincycletime  =  60;   {min. time in secs between following statistics}
  maxcycletime  =3600;   {max. time in secs between following statistics}

var
  _string     : string;
  _real       : real;
  new_period  : word;
  errorcode,i : integer;
  ch          : char;
  _Timer      : integer;
  _input      : inputtype;

begin
  MenuScreen('Input of Statistics Period');

  TextAttr:=LightGray+16*Blue;

  gotoxy(18,5);  write('at present the statistical evaluation of ');
  gotoxy(18,6);  write('actual phases takes place every ',StatisticsPeriod/60:1:0,' minutes');

  writeline(22);
  gotoxy (4,24);  write('  please note: the time interval is limited to ',
                  mincycletime/60.0:1:0,'...',maxcycletime/60:1:0,' min');

  TextAttr:=Yellow+16*Blue;
  gotoxy(18,8);  write('please enter a new time interval: ');


  new_period  :=StatisticsPeriod;
  _string     := '';
  _input      := inprogress;
  _Timer      := 4;
  NewTimerSecs(_Timer,InputPeriod);

  repeat

    gotoxy(53,8);   clreol;   write(_string,'  min'); gotoxy(wherex-5,wherey);

    repeat until keypressed or TimerExpired(_Timer);

    if keypressed then
    begin
      ch:=readkey;
      case ord(ch) of
        46,48..57 : _string:=_string+ch;                          {. 0..9}
                8 : _string:=copy(_string,1,length(_string)-1);   {backspace}
               27 : _input:=cancelled;                            {esc key}
               13 : if length(_string)=0
                    then _input:=ok
                    else
                    begin
               {$V-}  val(_string,_real,errorcode);    {$V+}
                      if (errorcode=0)
                      and (_real>=mincycletime/60.0)
                      and (_real<=maxcycletime/60.0)
                      then begin
                             New_Period:=round(_real)*60;
                             _input:=ok;
                           end
                      else _string:='';
                    end;
      end; {case of}
    end;   {if keypressed}

  until (_input=ok) or (_input=cancelled) or TimerExpired(_Timer);

  if (_input=ok) and (New_Period<>StatisticsPeriod) then
  begin
    StatisticsPeriod:=New_Period;
    for i:=1 to NoOfChoppers do
    if chopper[i].online then
    with chopper[i] do if PhaseFilesOK then Calculate_Mean(i,statistics);
    NewTimerSecs(StatisticsTimer,StatisticsPeriod);
  end;

  DisplayDefaultScreen;

end; {set_statisticsperiod}

{----------------------------------------------------------------------------}
procedure set_DataUpdatePeriod;
{ modifies time interval between successive      }
{ data acquisitions }

var

  _string     : string;
  password    : string;
  _real       : real;
  new_period  : word;
  errorcode,i : integer;
  ch          : char;
  _Timer      : integer;
  _input      : inputtype;

begin
  MenuScreen('Data Acquisition');

  TextAttr:=LightGray+16*Blue;

  gotoxy(12, 4);  write('at present data will be updated every : ',DataUpDatePeriod,' tics');
  writeline(14);
  gotoxy(10,16);  write('  please note:');
  gotoxy(10,18);  write('- n tics correspond to (n+1)*55 ms');


  {Input of Password}
  textattr:=yellow+16*blue;
  gotoxy(12, 6);  write('please enter your password : ');

  password    := '';
  _input      := inprogress;
  _Timer      := 4;
  NewTimerSecs(_Timer,InputPeriod);

  repeat

    gotoxy(42,6);   clreol;
    for i:=1 to length(password) do write('*');

    repeat until keypressed or TimerExpired(_Timer);

    if keypressed then
    begin
      ch:=readkey;
      case ord(ch) of
        65..90,97..122 : begin                      {A..Z,a..z}
                           ch:=upcase(ch);
                           password:=password+ch;
                         end;
                     8 : password:=copy(password,1,length(password)-1);   {backspace}
                    27 : _input:=cancelled;      {esc key}
                    13 : if (password='JR')      {return key}
                         or (password='FZJ')
                         or (password='SP')
                         or (password='KFA')
                         then _input:=ok
                         else _input:=cancelled;
      end; {case of}
    end;   {if keypressed}

  until (_input=ok) or (_input=cancelled) or TimerExpired(_Timer);


  {input of a new DataUpdatePeriod}
  if _input=ok then
  begin

    TextAttr:=Yellow+16*Blue;
    gotoxy(12, 8);  write('please enter another number of tics   : ');


    new_period  :=DataUpdatePeriod;
    _string     := '';
    _input      := inprogress;
    _Timer      := 4;
    NewTimerSecs(_Timer,InputPeriod);

    repeat

      gotoxy(52,8);   clreol;   write(_string);

      repeat until keypressed or TimerExpired(_Timer);

      if keypressed then
      begin
        ch:=readkey;
        case ord(ch) of
          46,48..57 : _string:=_string+ch;                          {. 0..9}
                  8 : _string:=copy(_string,1,length(_string)-1);   {backspace}
                 27 : _input:=cancelled;                            {esc key}
                 13 : if length(_string)=0
                      then _input:=ok
                      else
                      begin
                 {$V-}  val(_string,_real,errorcode);    {$V+}
                        if (errorcode=0)
                        then begin
                               New_Period:=round(_real);
                               _input:=ok;
                             end
                        else _string:='';
                      end;
        end; {case of}
      end;   {if keypressed}

    until (_input=ok) or (_input=cancelled) or TimerExpired(_Timer);

    if (_input=ok) then DataUpdatePeriod:=New_Period;

  end
  else
  begin
    textattr:=white+16*red;
    gotoxy(12, 8); write('    access denied! wrong password!    ');
    gotoxy(12,10); write(' - hit any key to return to program - ');
    repeat until keypressed or Timerexpired(_Timer);

    if keypressed then ch:=readkey;
  end;


  DisplayDefaultScreen;

end; {set_dataupdateperiod}

{----------------------------------------------------------------------------}

procedure display_graphics;
{displays graphical distribution of phases on request}

var
  i,n,triapos       : integer;
  ch                : char;
  _Timer            : integer;
  ChopperNo         : byte;
  _endflag          : boolean;

begin
  TextAttr:=LightGray+16*Blue;
  clrscr;

  ChopperNo:=1;
  while (not Chopper[ChopperNo].online)
  and   (ChopperNo<NoOfChoppers) do
  ChopperNo:=ChopperNo+1;

  if Chopper[ChopperNo].online then _endflag:=false else _endflag:=true;

  _Timer := 4;
  NewTimerSecs(_Timer,InputPeriod);

  repeat
    if not _endflag then
    with Chopper[ChopperNo].Statistics do
    begin

      TextAttr:=Yellow+16*Blue;      clrscr;
      TextAttr:=Black +16*LightGray;

      {output of measured values: mean, max,min, delta and resolution}
      gotoxy( 1,1);  clreol;
      gotoxy( 2,1);  write('Phase Distribution');
      gotoxy(38,1);  write('Chopper ',Chopper[ChopperNo].Name);

      TextAttr:=LightGray+16*Blue;
      gotoxy( 2,2);  write('nom  :',realtics2degree(statphase ,statspeed):8:3,'¯');
      gotoxy( 2,3);  write('min  :',realtics2degree(min       ,statspeed):8:3,'¯');
      gotoxy( 2,4);  write('max  :',realtics2degree(max       ,statspeed):8:3,'¯');
      gotoxy( 2,5);  write('delta:',realtics2degree(max-min+1 ,statspeed):8:3,'¯');
      gotoxy( 2,6);  write('mean :',realtics2degree(mean      ,statspeed):8:3,'¯');
      gotoxy( 2,7);  write('dev  :',realtics2degree(dev       ,statspeed):8:3,'¯');
      gotoxy( 2,9);  write(#26,'≤',#27,' = ',realtics2degree(resolution,statspeed):5:4,'¯');
      gotoxy(52,3);  write('# of measured phases: ',NomP);

      {avoiding division by zero}
      if resolution<1 then resolution:=1;

      {draw the gray triangular to indicate position of mean phase}
      triapos:=40+round((Mean-statphase)/Resolution);

      if  (triapos > 4) and (triapos <76) then
      begin
        gotoxy(triapos,25);  write(chr(30));
      end;


      {draw the horizontal line: red = outside gate, green = inside gate}
      gotoxy(5,24);
      for i:=5 to 75 do
      begin
        if  (i>=40.0-statgate/Resolution)
        and (i<=40.0+statgate/Resolution)
        then TextAttr:=Green+16*Blue
        else TextAttr:=  Red+16*blue;

        if (i mod 5) = 0
        then write('¬')
        else write('ƒ');
      end;

      {draw the vertical line to indicate the nominal phase}
      TextAttr:=Green+16*Blue;
      for i:=2 to 24 do
      begin
        gotoxy(40,i);
        write('≥');
      end;
      gotoxy(40,24); write('≈');


      {finally, draw the bars}
      TextAttr:=Yellow+16*Blue;
      for n:=1 to 80 do
      begin
        for i:=1 to Bar[n] do
        begin
          gotoxy(n,24-i);
          write('≤');
        end;
      end;

    end; {with chopper}

    repeat until TimerExpired(_Timer) or keypressed or _endflag;

    if keypressed then
    begin
      ch:=readkey;
      if   (ord(ch)=13) or (ord(ch)=27)     {carriage return or esc}
      then _endflag:= true
      else begin
             repeat
               ChopperNo:=ChopperNo+1;
               if ChopperNo>NoOfChoppers then ChopperNo:=1;
             until  Chopper[ChopperNo].online;
           end;
    end;

  until TimerExpired(_Timer) or _endflag;

  DisplayDefaultScreen;

end; {display_graphics}

{----------------------------------------------------------------------------}

procedure decode_refcommand(dataword:word);
{ decodes command word received from reference chopper        }
{ the command word includes the number of the leading chopper }
{ and which coincidence counters are active and passiv        }

var i : byte;

begin

  if CoincidenceStatus<>dataword then
  {command word differs from the previous stored in var CoincidenceStatus}

  begin
    CoincidenceStatus:=dataword;   {save new data to var CoincidenceStatus}


    { decoding the command word: }
    { the leading chopper is defined by a zero character of the two LOW bytes}
    { online choppers are defined by zero characters of the two HIGH bytes}

    { example: data word = 41439 = 1010 0001  1101 1111}
    { then the leading chopper is chopper 5 }
    { and coincidence counters 1,2,3,4 and 6 are active }

    for i:=1 to  7 do  if  ( (dataword shr i) and 1) <> 1
                       then Reference.LeadingChopper:=i;

    for i:=9 to 15 do  if  ( (dataword shr i) and 1) <> 1
                       then chopper[i-8].coinc_active:=true
                       else chopper[i-8].coinc_active:=false;


    DisplayDefaultScreen;     {update output screen}

  end;

end;   {proc decode_refcommand}

{----------------------------------------------------------------------------}

procedure AnalyzePackage(PackageString:string);
{analyzes a single package of a received block}

var
  DeviceNo          : byte;    {device number: chopper or reference electronics}
  DataId            : string;  {data identifier}
  DataValue         : word;    {data value}
  ErrorCode         : integer;
  x1,x2,xcode       : integer;

begin
{$V-}

  if copy (PackageString,8,2) = DoCheckSum(copy(PackageString,1,7))  {8th and 9th char = check sum}
  then  {CheckSum is Ok}
  begin
    val(copy(PackageString,2,1),DeviceNo,ErrorCode);         {2nd char = device number}
    if errorcode=0 then
    begin
      DataId   := copy (PackageString,3,1);                  {3rd char = data identifier}

      val('$'+copy (PackageString,4,4),DataValue,ErrorCode); {4th to 7th char = hexcoded data value}

      if errorcode=0 then
      begin
        if DeviceNo<>ReferenceNo then    {not the reference chopper}
        with Chopper[DeviceNo] do
        begin
          if DataId= id_command   then command     := DataValue;     {command word}
          if DataId= id_status    then begin
                                         OldStatus := status;
                                         status    := DataValue;     {status word}
                                       end;
          if DataId= id_refspeed  then begin
                                         RefSpeed    := DataValue;                  {reference speed}
                                         NomSpeed    := Refspeed*ratio2real(ratio); {nominal speed}
                                       end;
          if DataId= id_ratio     then begin
                                         Ratio       := DataValue;                  {chopper ratio}
                                         NomSpeed    := RefSpeed*ratio2real(ratio); {nominal speed}
                                       end;
          if DataId= id_actspeed  then begin
                                         OldSpeed  := ActSpeed;      {store previous actual speed}
                                         ActSpeed  := DataValue;     {store new data to actual speed}
                                       end;
          if DataId= id_nomphsLW  then NomPhase.LW := DataValue;     {NomPhase, low word}
          if DataId= id_nomphsHW  then NomPhase.HW := DataValue;     {NomPhase, high word}
          if DataId= id_gate      then GateWidth   := DataValue;     {gate width}
          if DataId= id_actphsLW  then ActPhase.LW := DataValue;     {actual phase, low word}
          if DataId= id_actphsHW  then ActPhase.HW := DataValue;     {actual phase, high word}
          if DataId= id_DRVcurr   then DriveCurrent:= DataValue;     {drive current}
          if DataId= id_azvolt    then begin
                                         OldAZVoltage:= AZVoltage;
                                         AZVoltage   := DataValue;   {auto zero voltage}
                                       end;
        end   {with chopper[deviceno] do ..}
        else  {Reference Chopper}
        with reference do
        begin
          if DataId= idref_command   then begin
                                          command  :=DataValue;      {command word}
                                          decode_refcommand(DataValue); {decodes online choppers and leading chopper}
                                        end;
          if DataId= idref_cgate     then gatewidth:= DataValue;   {gate width of coincidence counter}
          if DataId= idref_refspeed  then refspeed := Datavalue;   {masterspeed}

          if DataId= idref_phaseLW1  then nomphase[1].LW := DataValue;   {delay of master mark/ low  word}
          if DataId= idref_phaseHW1  then nomphase[1].HW := DataValue;   {high  word}
          if DataId= idref_phaseLW2  then nomphase[2].LW := DataValue;   {delay of master mark/ low  word}
          if DataId= idref_phaseHW2  then nomphase[2].HW := DataValue;   {high word}
          if DataId= idref_phaseLW3  then nomphase[3].LW := DataValue;   {delay of master mark/ low  word}
          if DataId= idref_phaseHW3  then nomphase[3].HW := DataValue;   {high word}
          if DataId= idref_phaseLW4  then nomphase[4].LW := DataValue;   {delay of master mark/ low  word}
          if DataId= idref_phaseHW4  then nomphase[4].HW := DataValue;   {high word}
          if DataId= idref_phaseLW5  then nomphase[5].LW := DataValue;   {delay of master mark/ low  word}
          if DataId= idref_phaseHW5  then nomphase[5].HW := DataValue;   {high word}
          if DataId= idref_phaseLW6  then nomphase[6].LW := DataValue;   {delay of master mark/ low  word}
          if DataId= idref_phaseHW6  then nomphase[6].HW := DataValue;   {high word}
          if DataId= idref_phaseLW7  then nomphase[7].LW := DataValue;   {delay of master mark/ low  word}
          if DataId= idref_phaseHW7  then nomphase[7].HW := DataValue;   {high word}
          if DataId= idref_radsensor then radialsensor   := DataValue+1; {radial sensor}
          if DataId= idref_cdelayHW  then coincdelay.HW  := DataValue;   {delay of coincidence signal}
          if DataId= idref_cdelayLW  then coincdelay.LW  := DataValue;

        end;    {with reference do ..}
      end;    {if errorcode datavalue}
    end;    {if errorcode chopperno}
  end
  else CheckSumOK:=false;   {CheckSum Error occured}

{$V+}

end;  {proc AnalyzePackage}

{----------------------------------------------------------------------------}

procedure decode_datablock(var BlockString:string);
{  cuts a block of data (coming from the reference electronics or     }
{  from a chopper) into packages and calls procedure AnalyzePackage   }

var
  k             : integer;
  PackageString : string;

begin

  k             :=1;
  PackageString :='';
  CheckSumOK    :=true;  {initiates CheckSumOK}

  repeat
    k:=k+1;

    if ((BlockString[k]='#') or (BlockString[k]='$'))
    then begin
           PackageString:='#'+Packagestring;
           if length(PackageString)=9 then AnalyzePackage(PackageString);
           PackageString:='';
         end
    else PackageString:=PackageString+BlockString[k];

  until (BlockString[k]='$') or (k=255);


  blockstring:='';
end; {decode_datablock}

{----------------------------------------------------------------------------}

function sendhostspeed2uC(HostPar: HostCmdParType):integer;
{modified Feb 2006}

var
  ReceivedData        : array[1..2*NoOfChoppers+1] of word;
  ReceivedRefSpeed    : word;
  ReceivedNumerator,
  ReceivedDenominator : array[1..NoOfChoppers] of word;

  OldLeadingSpeed,
  NewLeadingSpeed     : real;     {former and new speed of leading chopper}
  NewCoincidencegate  : word;
  errorcode,i         : integer;


begin

  i:=1;

  {$V-}
  repeat
    {extract data from received string}
    if (length(HostPar.par[i])>0) then
    begin
      val(HostPar.par[i],ReceivedData[i],errorcode);
      if errorcode<>0 then  errorcode:=HCMD_ILLEGAL_PARAMETER;
    end
    else errorcode:=HCMD_ILLEGAL_PARAMETER;

    i:=i+1
  until (i>2*NoOfChoppers+1) or (errorcode<>0);
  {$V+}


  if errorcode=0 then
  begin
    ReceivedRefSpeed:=ReceivedData[1];

    for i:=1 to NoOfChoppers do
    begin
      ReceivedNumerator  [i]:=ReceivedData[2*i  ];
      ReceivedDenominator[i]:=ReceivedData[2*i+1];
    end;

    {check reference speed}
    if  (ReceivedRefSpeed<minspeed)
    or  (ReceivedRefSpeed>maxspeed)
    then errorcode:=HCMD_OUT_OF_RANGE;

    {check values numerators and denominators}
    if errorcode=0 then
    begin
      for i:=1 to NoOfChoppers do
      if (  ReceivedNumerator  [i]<MinNumerator)
      or (  ReceivedNumerator  [i]>MaxNumerator)
      or (  ReceivedDenominator[i]<MinDenominator)
      or (  ReceivedDenominator[i]>MaxDenominator)
      {not 1/N AND not N/N+1}
      or ( (ReceivedNumerator  [i]<>1) and ((ReceivedNumerator[i]+1)<>ReceivedDenominator[i]))
      then errorcode:=HCMD_OUT_OF_RANGE;

      {check resulting chopper speeds}
      if errorcode=0 then
      for i:=1 to NoOfChoppers do
      if   (1.0*ReceivedRefSpeed*ReceivedNumerator[i]/ReceivedDenominator[i]<minspeed)
      or   (1.0*ReceivedRefSpeed*ReceivedNumerator[i]/ReceivedDenominator[i]>maxspeed)
      then errorcode:=HCMD_OUT_OF_RANGE;
    end;


    {transmission of received master speed}
    if errorcode=0 then
    begin

      {transmission of refspeed to reference chopper}
      send2RS232(ReferenceNo,idref_refspeed,ReceivedRefSpeed,Reference.AproStatus);


      {transmission of reference speed to real choppers}
      for i:=1 to NoOfChoppers do with chopper[i] do
      if online then
      begin
        OutageCounter.released:=false;   {pause outage counter}
        send2RS232(i,id_refspeed,ReceivedRefSpeed,AproStatus);
      end;

      {transmission of ratios to real choppers}
      for i:=1 to NoOfChoppers do with chopper[i] do
      if online
      then send2RS232(i,id_ratio,ratio2code(ReceivedDenominator[i],ReceivedNumerator[i]),AproStatus);


      {adjust the gatewidth of the coincidence counter: the former gate width }
      {given in degrees shall be kept also for the new speed                  }

      oldleadingspeed:=1.0*chopper[reference.leadingchopper].nomspeed;
      newleadingspeed:=1.0*ReceivedRefSpeed*ReceivedNumerator[reference.leadingchopper]/
                                            ReceivedDenominator[reference.leadingchopper];

      {new gate [tics] = old gate * oldspeed / newspeed}
      NewCoincidenceGate:=round(1.0*reference.gatewidth/newleadingspeed*oldleadingspeed);
      {send gate to coincidence counter of reference electronics}
      Send2RS232(ReferenceNo,idref_cgate,NewCoincidenceGate,Reference.AproStatus);


      {ratios previously stored to the reference chopper will AUTOMATICALLY}
      {be replaced by the new data. Note procedure compare_ratio_delay.    }

    end; {end of transmission}

  end; {end of transmission}

  sendhostspeed2uC := errorcode;


end; {sendhostspeed2uC}

{----------------------------------------------------------------------------}

function sendhostphase2uC(HostPar: HostCmdParType):integer;

var
  ErrorCode             : integer;
  i                     : byte;
  ReceivedPhase         : array[1..NoOfChoppers] of real;
  ReceivedPhaseHW,
  ReceivedPhaseLW       : array[1..NoOfChoppers] of word;

begin
  i:=1;

  {$V-}
  repeat
    {extract phase data from received string}
    if (length(HostPar.par[i])>0) then
    begin
      val(HostPar.par[i],ReceivedPhase[i],errorcode);

      if errorcode=0 then
      begin
        if ((ReceivedPhase[i]<minphase) or (ReceivedPhase[i]>maxphase))
             and (ReceivedPhase[i]<>0) then errorcode:=HCMD_OUT_OF_RANGE;
      end
      else
      begin
        errorcode:=HCMD_ILLEGAL_PARAMETER;
      end;
    end
    else
    begin
      errorcode:=0;
      ReceivedPhase[i]:=0;  { do not change phase }
    end;

    i:=i+1
  until (i>NoOfChoppers) or (errorcode<>0);
  {$V+}


  if ErrorCode=0 then
  begin

    {transmission of phases to real choppers}
    for i:=1 to NoOfChoppers do
    with Chopper[i] do
    if online and (ReceivedPhase[i]<>0) then
    begin
      {pause outage counter}
      OutageCounter.released:=false;
      {calculate high- and low-word}
      degree2phasedata(ReceivedPhase[i],NomSpeed,ReceivedPhaseHW[i],ReceivedPhaseLW[i]);
      {transmit lowword}
      Send2RS232(i,id_nomphsLW,ReceivedPhaseLW[i],AproStatus);
      {transmit highword}
      Send2RS232(i,id_nomphsHW,ReceivedPhaseHW[i],AproStatus);
    end;

    {phases previously stored to the reference chopper will automatically}
    {be replaced by the new data. Note procedure compare_ratio_delay.    }

  end; {if errorcode = 0}

  sendhostphase2uC := errorcode;

end; {proc sendhostphase2uC}

{----------------------------------------------------------------------------}

function sendhostgate2uC(HostPar: HostCmdParType):integer;

var
  ErrorCode      : integer;
  i              : byte;
  ReceivedGate   : array[1..NoOfChoppers] of real;
  ReceivedGateLW : word; {the lo-word variable of the gate}
  Dummy          : word; {is a dummy for the hi-word, which is always zero}

begin

  i:=1;

  {$V-}
  repeat
    if (length(HostPar.par[i])>0) then 
    begin
      val(HostPar.par[i],ReceivedGate[i],errorcode);
      if errorcode=0 then
      begin
       if ((ReceivedGate[i]<mingate) or (ReceivedGate[i]>maxgate))
           and (ReceivedGate[i]<>0) then errorcode:=HCMD_OUT_OF_RANGE;
      end
      else
      begin
        errorcode:=HCMD_ILLEGAL_PARAMETER;
      end;
    end
    else
    begin
      errorcode:=0;
      ReceivedGate[i]:=0;  { do not change gate width }
    end;

    i:=i+1

  until (i>NoOfChoppers) or (errorcode<>0);
  {$V+}

  if ErrorCode=0 then
  begin
    {transmission of gate widths}
    for i:=1 to NoOfChoppers do
    with Chopper[i] do
    if online and (ReceivedGate[i]<>0) then
    begin
      {pause outage counter}
      OutageCounter.released:=false;
      {calculate high- and low-word}
      degree2phasedata(ReceivedGate[i],nomspeed,Dummy,ReceivedGateLW);
      {transmit lowword, which is the new gate}
      Send2RS232(i,id_gate,ReceivedGateLW,AproStatus);
    end;

  end; {if errorcode = 0}

  sendhostgate2uC := errorcode;

end; {proc sendhostgate2uC}

{----------------------------------------------------------------------------}

function sendhostsensor2uC(HostPar: HostCmdParType):integer;

var
  ErrorCode      : integer;
  ReceivedSensor : byte;

begin

  {$V-}
  val(HostPar.par[1],ReceivedSensor,errorcode);
  {$V+}

  {check received data on range violations}
  if (errorcode=0) then
  begin
    if ((ReceivedSensor<1) or (ReceivedSensor>NoOfChoppers))
    then errorcode:=HCMD_OUT_OF_RANGE;
  end
  else
  begin
    errorcode:=HCMD_ILLEGAL_PARAMETER;
  end;

  {sensors range from 0..6; choppers from 1..7}
  ReceivedSensor:=ReceivedSensor-1;

  if ErrorCode=0 then
  begin
    {transmission of gate widths}
    with Reference do
    if online
    {transmit number of chosen radial sensor}
    then Send2RS232(ReferenceNo,idref_radsensor,ReceivedSensor,AproStatus);
  end; {if errorcode = 0}

  sendhostsensor2uC := errorcode;

end; {proc sendhostsensor2uC}

{----------------------------------------------------------------------------}

function sendhostcoincdelay2uC(HostPar: HostCmdParType):integer;

var
  ErrorCode                 : integer;
  ReceivedCoincDelay        : real;
  CDelayHW,CDelayLW : word;

begin

  {$V-}
  val(HostPar.par[1],ReceivedCoincDelay,errorcode);
  {$V+}

  {check received data on range violations}
  if (errorcode=0) then
  begin
    if ((ReceivedCoincDelay<MinCoincDelay)
    or  (ReceivedCoincDelay>MaxCoincDelay))
    then errorcode:=HCMD_OUT_OF_RANGE;
  end
  else
  begin
    errorcode:=HCMD_ILLEGAL_PARAMETER;
  end;



  if ErrorCode=0 then
  begin
    us2coincidencedata(ReceivedCoincDelay,CDelayHW,CDelayLW);

    {transmission of gate widths}
    with Reference do
    if online
    {transmit number of chosen radial sensor}
    then begin
           Send2RS232(ReferenceNo,idref_CdelayHW,CDelayHW,AproStatus);
           delay(200);
           Send2RS232(ReferenceNo,idref_CdelayLW,CDelayLW,AproStatus);
           delay(200);
         end;
  end; {if errorcode = 0}

  sendhostcoincdelay2uC := errorcode;

end; {proc sendhostcoincdelay2uC}

{----------------------------------------------------------------------------}

function sendhostcommand2uC(HostPar: HostCmdParType):integer;var
  ErrorCode      : integer;
  i              : byte;
  ReceivedCommand: array[1..NoOfChoppers] of byte;

begin

  i:=1;

  {$V-}
  repeat
    if (length(HostPar.par[i])>0) then 
    begin
      val(HostPar.par[i],ReceivedCommand[i],errorcode);
      if errorcode=0 then
      begin
       if ((ReceivedCommand[i]<0) or (ReceivedCommand[i]>7))
           and (ReceivedCommand[i]<>0) then errorcode:=HCMD_OUT_OF_RANGE;
      end
      else
      begin
        errorcode:=HCMD_ILLEGAL_PARAMETER;
      end;
    end
    else
    begin
      errorcode:=0;
      ReceivedCommand[i]:=0;  { do not change command }
    end;

    i:=i+1

  until (i>NoOfChoppers) or (errorcode<>0);
  {$V+}

  if ErrorCode=0 then
  begin
    {transmission of gate widths}
    for i:=1 to NoOfChoppers do
    with Chopper[i] do
    if online and (ReceivedCommand[i]<>0) then
    begin
      {pause outage counters}
      outagecounter.released:=false;
      Send2RS232(i,id_command,ReceivedCommand[i],AproStatus);
    end;

  end; {if errorcode = 0}

  sendhostcommand2uC := errorcode;

end; {proc sendhostcoincdelay2uC}

{----------------------------------------------------------------------------}

procedure get_block(ChopperNumber:byte; var DataString:string; var Apro : AproType);
{ calls for data of Chopper 'Number' from interface}
{ and saves the data string to variable DataString}

var ChopperString, RequestString : string;
    ecOK : integer;
begin
  ecOK := 0;
  {convert choppernumber to char}
  str(ChopperNumber,ChopperString);

  {sending the 'request' to the number}
  RequestString:='#'+ChopperString+'0000000$';
  putdatastring(ComPortChopper,RequestString,Apro);
  delay(50);

  {try to receive a datastring from the chopper}
  DataString :='';
  GetDataString(ComPortChopper,Datastring,Apro);

  {if flag is set display port status and received datastring}
  if DataChopper_Flag then
  begin
    writeln(time2string,'__________________________________________________________________');
    writeln('putstatus:',apro.putstatus:5    ,'   ',
            'outbuffer:',apro.outbufferused:5,'   ',
            'chars sent:',length(RequestString):3);
    writeln(requeststring);

    writeln('getstatus:',apro.getstatus:5  ,'   ',
            'inbuffer :',apro.inbufferused:5,'   ',
            'chars received:',length(datastring):3);

    if Apro.GetStatus=ecOK then  writeln(datastring);

  end;

end; {proc get_block}

{----------------------------------------------------------------------------}

{new dec 2005}
function ChkCheckSum(var command : string; force_cs:boolean; var expexted_cs: word):boolean;
var 
  i,l  : integer;
  sum  : word;
  chk  : boolean;
  errorcode : integer;
  readchksum : word;
  cs_found : boolean;

begin

  l:=length(command);

  i := 2;
  sum := 0;
  chk := false;
  cs_found := false;

  while ((i<l) and not cs_found) do
  begin

    if (command[i] = '{') then
    begin
      cs_found:=true;
      if ( (command[l-1] = '}') and (i<(l-2))) then
      begin
        { i+1 .. l-2 should contain valid checksum }
        
        {$V-}
        val(copy(command,i+1,l-i-2),readchksum,errorcode);
        {$V+}
        if ((errorcode=0) and (sum=readchksum)) then
        begin
          chk := true;
          { checksum is correct, remove it from string }
          command := copy(command,1,i-1)+'$';
        end;
      end
    end
    else if (command[i] = '}') then
    begin 
      cs_found:=true;
    end
    else
    begin
      sum := sum + ord(command[i]);
    end;

    i:=i+1;
  end;

  if (cs_found) then
    ChkCheckSum := chk
  else
    ChkCheckSum := not force_cs;

  expexted_cs:=sum;

end;

{----------------------------------------------------------------------------}

{new dec 2005}

procedure get_host_command(var host_cmd:string; var host_cmd_status:CmdStatusType; var apro:aprotype);
var
  i             : integer;
  ch            : char;
  NewString     : string;
  read_from_com : boolean;
  expexted_cs   : word;
  ecOK          : integer;
begin
  ecOK := 0;
  if ((host_cmd_status <> cst_waiting) and (host_cmd_status <> cst_started)) then
  begin
    host_cmd_status := cst_waiting;
    host_cmd := '';
  end;


  repeat  {until a command is found or the com buffer has been read}

    if (length(host_cmd_buffer) > 0) then
    begin
      {some characters are left from the previous call}
      read_from_com  := false;
      NewString      := host_cmd_buffer;
      host_cmd_buffer:= '';
    end
    else
    begin
      {read com buffer}
      read_from_com := true;
      NewString     :='';
      getdatastring(ComPortHost,NewString,Apro);
      if (length(NewString)>0) then
      begin
        if HostEchoCmd then PutDataString(ComPortHost,NewString,Apro);

        if DataHost_Flag then
        begin
          writeln(time2string,' getstatus:',apro.getstatus:5  ,'   ',
                  'inbuffer :',apro.inbufferused:5,'   ',
                  'chars received:',length(NewString):3);
          if Apro.GetStatus=ecOK then  writeln('>>>',NewString,'<<<');
        end;
      end;
    end;

    i := 1;
    while ((i<=length(NewString)) and ((host_cmd_status = cst_started) or (host_cmd_status = cst_waiting))) do
    begin
      ch := NewString[i];
      if (ch = '#') then
      begin
        if false and (host_cmd_status = cst_started) then  {cgt: disabled, check if needed }
        begin
          host_cmd_status := cst_error_frm;
          i:=i-1; { leave '#' for next iteration }
          if DataHost_Flag then
            writeln(time2string,' Frame Error: received:',host_cmd);
        end
        else
        begin
          host_cmd_status := cst_started;
          host_cmd := ch;
        end;
      end
      else if (ch = '$') then
      begin
        host_cmd := host_cmd + ch;
        if (host_cmd_status = cst_started) then
        begin
          host_cmd_status := cst_complete;
        end
        else
        begin
          host_cmd_status := cst_error_frm;
          if DataHost_Flag then
            writeln(time2string,' Frame Error: received:',host_cmd);
        end;
      end
      else
      begin
        host_cmd := host_cmd + ch;
      end;

      i := i + 1;
    end;

    { copy received bytes into buffer if there are more bytes after a command has been detected }
    host_cmd_buffer := '';
    while (i<=length(NewString)) do
    begin
      host_cmd_buffer := host_cmd_buffer + NewString[i];
      i := i+1;
    end;

  until (read_from_com or (host_cmd_status = cst_complete) or (host_cmd_status = cst_error_frm));


  if (host_cmd_status = cst_complete) then
  begin
    {if flag is set display port status and received datastring}
    if DataHost_Flag then
    begin
      writeln('__________________________________________________________________');
      writeln(time2string,' Got Host Command: '+host_cmd);
    end;

    if (not ChkCheckSum(host_cmd,HostForceCS,expexted_cs)) then
    begin
      host_cmd_status := cst_error_chk;
      if DataHost_Flag then
        writeln('            Checksum Error: expected {',expexted_cs,'}');
    end;

  end;

end;




{----------------------------------------------------------------------------}

function GetResultStr(cmd:CmdType):string;
var
 i : integer;
 datastring : string;
 resultstr  : string;
 dummy1,dummy2,dummy3 : string;

begin
  resultstr:='';


  if (cmd<>RRS) and (cmd<>RCD) then
  begin
    for i:=1 to NoOfChoppers do with chopper[i] do
    begin
      if online then      {chopper is online!}
      case cmd of
           RMS : begin
                   str(refspeed                :1,dummy1);      {modified Apr19,2006}
                   str(ratio2numerator  (ratio):1,dummy2);
                   str(ratio2denominator(ratio):1,dummy3);
                   datastring:=dummy1+':'+dummy2+':'+dummy3;
                 end;
           RNS : str(ratio2real(ratio)*refspeed:0:1,datastring);  {modified Feb 2006}
           RAS : str(actspeed,datastring);
           RNP : str(inttics2degree(nomphase.HW,nomphase.LW,nomspeed):0:3,datastring);
           RAP : str(inttics2degree(actphase.HW,actphase.LW,nomspeed):0:3,datastring);
           RGW : str(inttics2degree(          0,  gatewidth,nomspeed):0:3,datastring);
           RCO : str(command                         , datastring);
           RLC : str(command                         , datastring);
           RSC : str(status                          , datastring);
           RDC : str(data2drvCurr(drivecurrent)  :0:1, datastring);
           RAV : str(data2AZvolt(AZVoltage)      :0:1, datastring);
           else datastring:='x';
      end
      else datastring:='x';   {chopper is OFFline!}

      if (i>1) then resultstr:=resultstr+':';
      resultstr:=resultstr+datastring;
    end;
  end

  else
  begin
    with reference do
    begin
      if online then
      case cmd of
             RRS : str(radialsensor:1          , datastring);
             RCD : str(coincidencetics2us(coincdelay.HW,coincdelay.LW):0:3,datastring);
             else datastring:='x';
      end
      else datastring:='x';   {chopper is OFFline!}
    end;

    resultstr:=datastring;
  end;


  GetResultStr:= resultstr;

end;

{----------------------------------------------------------------------------}


{new dec 2005}
procedure host_read_para(cmd: CmdType;cmdstr: string; HostPar: HostCmdParType; var Apro: AproType);
var
 datastring : string;
 transmitstring : string;

begin

  if (HostPar.count<>0)
  then begin
    host_cmd_error(ComPortHost,DataHost_Flag,HCMD_WRONG_PARAMETER_NUMBER,cmdstr,Apro);
  end
  else
  begin
    transmitstring:='#'+cmdstr+':'+GetResultStr(cmd);
    str(CalcCheckSum(transmitstring),datastring);
    transmitstring:=transmitstring+'{'+datastring+'}$';
    PutDataString(ComPortHost, transmitstring, Apro);

    if DataHost_Flag then
    begin
      writeln(time2string,' Send to Host:',transmitstring);
      writeln('__________________________________________________________________');
    end;

  end;
end;

{----------------------------------------------------------------------------}

procedure host_set_para(cmd: CmdType; cmdstr: string; HostPar: HostCmdParType; var Apro: AproType);
var
  errorcode : integer;

begin

  {modified Feb 2006}
  if                                    (HostPar.count< 1)
  or  (   (cmd= SMS)               and  (HostPar.count<>2*NoOfChoppers+1) )
  or  (  ((cmd= SSR) or (cmd=SCD)) and  (HostPar.count<>1               ) )
  or  (   (cmd<>SMS)               and  (HostPar.count> NoOfChoppers    ) )
  {end of modification}
  then  host_cmd_error(ComPortHost,DataHost_Flag,HCMD_WRONG_PARAMETER_NUMBER,cmdstr,Apro)

  else
  begin
    case cmd of
         SMS : errorcode := sendhostspeed2uC(HostPar);
         SPH : errorcode := sendhostphase2uC(HostPar);
         SGW : errorcode := sendhostgate2uC (HostPar);
         SSR : errorcode := sendhostsensor2uC(HostPar);
         SCD : errorcode := sendhostcoincdelay2uC(HostPar);
         SCO : errorcode := sendhostcommand2uC(HostPar);
         else  errorcode := HCMD_UNKNOWN_COMMAND;
     end;

    if (errorcode<>0)
    then host_cmd_error(ComPortHost,DataHost_Flag,errorcode,cmdstr,Apro)
    else host_cmd_ok   (ComPortHost,DataHost_Flag,cmdstr,Apro);
  end;
end;

{----------------------------------------------------------------------------}


{new dec 2005}

procedure ProcessCommand(command:string; var Apro: AproType);
var
  cmd       : string;
  parameter : string;
  i,l       : integer;
  HostPar   : HostCmdParType;

begin

  l:=length(command);

  if (l<5) { command must have at least '#' + 3 byte + '$'}
  then host_cmd_error(ComPortHost,DataHost_Flag,HCMD_UNKNOWN_COMMAND,'???',Apro)
  else
  begin

    cmd:='';
    {command is always character 2 to 4}
    for i:=2 to 4 do cmd := cmd + upcase(command[i]);

    {??? verstehe ich nicht: wieso l-5 ???}
    if (l>5) then parameter := copy(command,5,l-5)
             else parameter := '';

    split_param(parameter,HostPar);

    {Read Commands}
     if      (cmd='RNS') then host_read_para(RNS,'RNS',HostPar,Apro)     {read nomspeed}
     else if (cmd='RMS') then host_read_para(RMS,'RMS',HostPar,Apro)     {read refspeed and ratios, new April 2006}
     else if (cmd='RAS') then host_read_para(RAS,'RAS',HostPar,Apro)     {read actspeed}
     else if (cmd='RNP') then host_read_para(RNP,'RNP',HostPar,Apro)     {read nomphase}
     else if (cmd='RAP') then host_read_para(RAP,'RAP',HostPar,Apro)     {read actphase}
     else if (cmd='RGW') then host_read_para(RGW,'RGW',HostPar,Apro)     {read gate width}
     else if (cmd='RLC') then host_read_para(RLC,'RLC',HostPar,Apro)     {read last command}
     else if (cmd='RRS') then host_read_para(RRS,'RRS',HostPar,Apro)     {read reference radial sensor}
     else if (cmd='RCD') then host_read_para(RCD,'RCD',HostPar,Apro)     {read reference radial sensor}
     else if (cmd='RSC') then host_read_para(RSC,'RSC',HostPar,Apro)     {read status code}
     else if (cmd='RDC') then host_read_para(RDC,'RDC',HostPar,Apro)     {read actual drive current}
     else if (cmd='RAV') then host_read_para(RAV,'RAV',HostPar,Apro)     {read autozero voltage}
     else if (cmd='RCO') then host_read_para(RCO,'RCO',HostPar,Apro)     {read last command}

    {echo command}
    else if (cmd='ECH') then host_echo_cmd(ComPortHost,DataHost_Flag,parameter,Apro)              {echo parameter back}

    {Set Commands}
    else if (cmd='SMS') then host_set_para(SMS,'SMS',HostPar,Apro)     {set speed of Master, other have fixed speed}
    else if (cmd='SPH') then host_set_para(SPH,'SPH',HostPar,Apro)     {set phase}
    else if (cmd='SGW') then host_set_para(SGW,'SGW',HostPar,Apro)     {set Gate width}
    else if (cmd='SSR') then host_set_para(SSR,'SSR',HostPar,Apro)     {set sensor}
    else if (cmd='SCD') then host_set_para(SCD,'SCD',HostPar,Apro)     {set coincidence delay}
    else if (cmd='SCO') then host_set_para(SCO,'SCO',HostPar,Apro)     {set coincidence delay}

    else host_cmd_error(ComPortHost,DataHost_Flag,HCMD_UNKNOWN_COMMAND,'???',Apro);

  end;
end;


{----------------------------------------------------------------------------}

{new dec 2005}

procedure HostCommunication(var HostString:string; var Apro: AproType);
begin

  get_host_command(host_cmd, host_cmd_status, apro);

  if (host_cmd_status = cst_error_frm)
  then host_cmd_error(ComPortHost,DataHost_flag,HCMD_FRAME_ERROR,'???',Apro)
  else if (host_cmd_status = cst_error_chk)
       then host_cmd_error(ComPortHost,DataHost_Flag,HCMD_CHECKSUM_ERROR,'???',Apro)
       else if (host_cmd_status = cst_complete)
       then ProcessCommand(host_cmd,Apro);

end; {proc HostCommunication}

{----------------------------------------------------------------------------}

procedure display_ChopperData(ChopperNo:byte);
{standard screen output displays all data of Chopper 'ChopperNo' on the screen}

var mark : byte;

begin

  with Chopper[ChopperNo] do
  if online then
  begin

    textattr:=black+16*lightgray;

    gotoxy(column[chopperno],2);

    mark:=0;
    if chopperno=reference.RadialSensor   then mark:=mark+1;
    if chopperno=reference.LeadingChopper then mark:=mark+2;

    case mark of
            0 : write(                    Chopper[chopperno].Name:len);
            1 : write(chr( 9)+' '    :len-2,Chopper[chopperno].Name:2);
            2 : write(' '+chr(16)    :len-2,Chopper[chopperno].Name:2);
            3 : write(chr( 9)+chr(16):len-2,Chopper[chopperno].Name:2);
    end;



    if Convert_Flag then
    begin  {and convert data to physical units for the display}
      TextAttr:=LightGray+16*Blue;


      gotoxy(column[ChopperNo],line_outage);
      if outagecounter.released
      then write(outage2percent(outagecounter):len  :3)
      else write(outage2percent(outagecounter):len-1:3,'p');

      TextAttr:=Yellow+16*Blue;

      {modified Apr 27, 2006}
      gotoxy(column[ChopperNo],line_actspeed);
      if   ((status and stat_nomspeed) = stat_nomspeed)
      and  ( abs(actspeed-nomspeed)    < 3            )
      then write(nomspeed:len:0)    {to avoid variation of actspeed when nomspeed is achieved}
      else write(actspeed:len  );

      gotoxy(column[ChopperNo],line_actphase);
      if Phaseinus_Flag
      then write(inttics2us    (ActPhase.HW,ActPhase.LW)         :len:3)
      else write(inttics2degree(ActPhase.HW,ActPhase.LW,nomspeed):len:3);

      TextAttr:=LightGray+16*Blue;

      gotoxy(column[ChopperNo],line_command);
      write(Command2String(Command):len);

      gotoxy(column[ChopperNo],line_nomspeed);
      write(nomspeed:len:0);

      gotoxy(column[ChopperNo],line_ratio);
      write(ratio2string(ratio):len);

      gotoxy(column[ChopperNo],line_nomphase);
      if Phaseinus_Flag
      then write(inttics2us    (NomPhase.HW,NomPhase.LW)         :len:3)
      else write(inttics2degree(NomPhase.HW,NomPhase.LW,nomspeed):len:3);

      gotoxy(column[ChopperNo],line_gate);
      if Phaseinus_Flag
      then write(inttics2us    (0,GateWidth)         :len:3)
      else write(inttics2degree(0,GateWidth,nomspeed):len:3);

      with statistics do
      begin
        if Phaseinus_Flag
        then begin
               gotoxy(column[ChopperNo],line_mean);
               write(realtics2us (mean)         :len:3);
               gotoxy(column[ChopperNo],line_meandev);
               write(realtics2us (dev)          :len:3);
             end
        else begin
               gotoxy(column[ChopperNo],line_mean);
               write(realtics2degree(mean,statspeed):len:3);
               gotoxy(column[ChopperNo],line_meandev);
               write(realtics2degree(dev,statspeed):len:3);
             end


      end;

      gotoxy(column[ChopperNo]+1,line_DCsupp);
      if (status and stat_DCon) = stat_DCon
      then begin textattr:=white+16*green; write(' on  ':len-1); end
      else begin textattr:=white+16*red;   write('off  ':len-1); end;


      gotoxy(column[ChopperNo]+1,line_drivecurr);
      if (status and stat_DriveON) = stat_DriveON
      then textattr:=white+16*green
      else textattr:=white+16*red;
      write(' ',Data2DrvCurr(DriveCurrent):len-4:2,' A');


      gotoxy(column[ChopperNo]+1,line_drivemode);
      if (status and stat_DriveON) = stat_DriveON
      then begin
             textattr:=white+16*green;
             if (status and stat_DCMode) = stat_DCMode
             then write('DC  ':len-1)
             else write('AC  ':len-1);
           end
      else begin
             textattr:=white+16*red;
             write(' off  ':len-1);
           end;

      gotoxy(column[ChopperNo]+1,line_bearing);
      if (status and stat_MBon)=stat_MBon
      then textattr:=white+16*green
      else textattr:=white+16*red;
      write(' ',Data2AZVolt(AZVoltage):len-4:2,' V');


      gotoxy(column[ChopperNo]+1,line_interface);
      if CheckSumOK                              {checksum error?}
      then begin textattr:=white+16*green; write('ok  ':len-1); end
      else begin textattr:=white+16*red;   write('cs error':len-1); end;

    end
    else    {display data as received from the ÊC}
    begin

      TextAttr:=Yellow+16*Blue;

      gotoxy(column[ChopperNo],line_actspeed);
      write(ActSpeed:len);

      gotoxy(column[ChopperNo],line_actphase);
      write(ActPhase.HW*65536+ActPhase.LW:len);

      TextAttr:=LightGray+16*Blue;

      gotoxy(column[ChopperNo],line_command);
      write(Command:len);

      gotoxy(column[ChopperNo],line_nomspeed);
      write(nomspeed:len:0);

      gotoxy(column[ChopperNo],line_ratio);
      write(ratio:len);

      gotoxy(column[ChopperNo],line_nomphase);
      write(NomPhase.HW*65536+NomPhase.LW:len);

      gotoxy(column[ChopperNo],line_gate);
      write(GateWidth:len);

      gotoxy(column[ChopperNo],line_drivecurr);
      write(DriveCurrent:len);

      gotoxy(column[ChopperNo],line_bearing);
      write(AZVoltage:len);

      gotoxy(column[ChopperNo],line_interface);
      write(status:len);


    end;


  end; {with chopper[chopperno]}

end; {display_ChopperData}

{----------------------------------------------------------------------------}

procedure display_reference;
{displays all data of the reference electronics on request}

const headline=blue+16*cyan;

var
  ch    : char;
  i,chopperno     : byte;
  _timer: integer;

begin
  _Timer := 4;
  NewTimerSecs(_timer,InputPeriod);

  menuscreen('status of master chopper');

  display_return2program;

  {title}
  textattr:=headline;
  gotoxy(2,3);    write(' coincidence      ref.-speed ');


  {output of names of choppers and reference}
  textattr:=lightgray+16*blue;
  gotoxy(3, 4);  write(reference.name);

  for i:=1 to NoOfChoppers do
  begin  gotoxy(3,i+4);  write(chopper[i].name);  end;


  {output of coincidence activ/passive}

  for i:=1 to NoOfChoppers do
  begin
    gotoxy(8,i+4);
    if chopper[i].coinc_active then write('active ')
                               else write('passive');
  end;

  {output of reference speeds}

  gotoxy(20, 4);
  with reference do if online then write(refspeed:6,' rpm');

  for i:=1 to NoOfChoppers do
  with chopper[i] do
  if online then
  begin
    gotoxy(20,i+4); write(refspeed:6,' rpm');
  end;


  {output of leading chopper}
  textattr:=yellow+16*blue;
  gotoxy(30,reference.leadingchopper+4);
  write(' ',chr(17),' Leading Chopper');


  {output of command word}

  textattr:=headline;
  gotoxy(52,3); write(' command word     ');

  textattr:=lightgray+16*blue;
  gotoxy(53,4); write(reference.command:1);

  {output of the gatewidth of the coincidence counter}
  with reference do
  begin
    textattr:=headline;
    gotoxy(52,6); write(' coincidence gate ');
    textattr:=lightgray+16*blue;
    gotoxy(53,7); write(gatewidth:1,' counts');
    gotoxy(53,8); write(coincidencetics2us (0,gatewidth):4:3,' us');
    gotoxy(53,9); write(coincidencetics2degree(0,gatewidth,chopper[leadingchopper].nomspeed):4:3,chr(248),
         ' at ',chopper[leadingchopper].nomspeed:1:0,' rpm');
  end;

  {new April 2006: output of the delay of the coincidence signal}
  with reference do
  begin
    textattr:=headline;
    gotoxy(52,11); write(' delay of coincidence signal ');
    textattr:=lightgray+16*blue;
    gotoxy(53,12); write(coincdelay.HW,'*65536+',coincdelay.LW,' counts');
    gotoxy(53,13); write(coincidencetics2us(coincdelay.HW,coincdelay.LW):4:3,' us');
  end;





  textattr:=headline;
  gotoxy( 2,15);   write('          delays stored to   ');
  gotoxy( 2,16);   write('        chopper       master ');


  textattr:=lightgray+16*blue;

  for ChopperNo:=1 to NoOfChoppers do
  begin
    gotoxy(2,16+chopperno);

    {display chopper data}
    with chopper[ChopperNo] do
    begin
      write(name:2);
      if online then write(inttics2us(nomphase.HW,NomPhase.LW):10:3,' us');
    end;

    {display data of referenceelectronics}
    if chopper[ChopperNo].online then
    with reference do
    write(inttics2us(NomPhase[chopperno].HW and $FF,NomPhase[ChopperNo].LW):10:3,' us');

  end;



  {output of denominators of ratios}


  textattr:=headline;
  gotoxy(40,15);   write('     ratios stored to ');
  gotoxy(40,16);   write('     chopper   master ');


  textattr:=lightgray+16*blue;
  for ChopperNo:=1 to NoOfChoppers do
  begin

    {display chopper data}
    with chopper[ChopperNo] do
    begin
      gotoxy(40,16+chopperno);  write(name:2);                {name}
      gotoxy(48,wherey);
      if online then write('x/',ratio and $FF:2);  {denominator of ratio}
    end;

    {display data of referenceelectronics}
    gotoxy(57,16+chopperno);
    if chopper[chopperno].online then
    with reference do
    write('x/',nomphase[ChopperNo].HW shr 8:2); {denominator is 'hidden' at two high bytes of Hiword of delay}

  end;



  repeat until keypressed or TimerExpired(_timer);
  if keypressed then ch:=readkey;

  DisplayDefaultScreen;

end; {procedure display_reference}

{----------------------------------------------------------------------------}

procedure display_address;
{displays various informations on request}

var
  ch    : char;
  _timer: integer;

begin
  _Timer := 4;
  NewTimerSecs(_timer,InputPeriod);

  MenuScreen('contact');

  display_return2program;

  window(25,10,60,18);
  textattr:=green+16*black;
  clrscr;

  window(24,9,58,17);
  TextAttr:=black+16*lightgray;
  clrscr;

  writeln('                                 ');
  writeln('  contacts:                      ');
  writeln('                                 ');
  writeln('  JÅrgen RÑbiger                 ');
  writeln('  raebiger@gmx.li                ');
  writeln('                                 ');
  writeln('  Stephan Polachowski            ');
  writeln('  s.polachowski@fz-juelich.de    ');


  repeat until keypressed or TimerExpired(_timer);
  if keypressed then ch:=readkey;


  window(1,1,80,25);
  DisplayDefaultScreen;

end; {procedure _info}

{----------------------------------------------------------------------------}

procedure select_radialsensor;

var
  _timer          : integer;
  ch              : char;
  _input          : inputtype;
  sensor,i,ChopperNo        : byte;

begin

  menuscreen('selecting a radial sensor');

  textattr:=lightgray+16*blue;
  gotoxy(24,3); write('Please select a chopper whose');
  gotoxy(24,4); write('radial amplitude shall be displayed');

  textattr:=lightgray+16*Blue;
  gotoxy(20,22);  write(chr(16),' use ',chr(24),' or ',chr(25),' or space bar to select a chopper');
  gotoxy(20,23);  write(chr(16),' hit <return key> to return to program');


  _input:=inprogress;
  Sensor:=1;                         {set cursor position}
  _Timer := 4;
  NewTimerSecs(_timer,InputPeriod);

  repeat
    {display chopper names}
    for ChopperNo:=1 to NoOfChoppers do
    with chopper[ChopperNo] do
    begin
      gotoposition(1,ChopperNo); gotoxy(32,wherey+2);
      textattr:=black+16*cyan;
      write(name:8,'     ');
    end;


    {highlight the cursor position}
    textattr:=black+16*lightcyan;
    gotoposition(1,sensor);      gotoxy(32,wherey+2);
    write(chopper[sensor].name:8,'     ');
    gotoxy(20,wherey);


    {wait for input}
    repeat until keypressed or TimerExpired(_timer);


    if keypressed then
    begin
      ch:=readkey;

      case ord(ch) of
           27 : _input:=cancelled;             {esc key}
           13 : _input:=ok;                    {carriage return}
           32 : begin                          {space bar}
                  sensor:=(sensor+1);
                  if sensor>NoOfChoppers then sensor:=1;
                end;
            0 : begin
                  ch:=readkey;
                  case ord(ch) of
                     72 : begin                 {up arrow}
                            sensor:=sensor-1;
                            if sensor=0 then sensor:=NoOfChoppers;
                          end;
                     80 : begin                 {down arrow}
                            sensor:=(sensor+1);
                            if sensor>NoOfChoppers then sensor:=1;
                          end;
                  end;
                end;
      end;
    end;

    {gotoxy(5,20); write(cursor);}

  until (_input=cancelled) or (_input=ok) or TimerExpired(_timer);


  {chopper 1..7 correspond to sensor 0..6}

  if _input=ok then
  with Reference
  do send2RS232(ReferenceNo,idref_RadSensor,sensor-1,AproStatus);

end;

{----------------------------------------------------------------------------}

procedure next_radialsensor;
{sensors range from 0..6; choppers from 1..7}
var nextsensor : shortint;

begin
  nextsensor:=reference.radialsensor;
  if nextsensor=NoOfChoppers then nextsensor:=0;

  send2RS232(ReferenceNo,idref_RadSensor,NextSensor,Reference.AproStatus);
end;

{----------------------------------------------------------------------------}

procedure previous_radialsensor;
{sensors range from 0..6; choppers from 1..7}
var previoussensor : shortint;

begin
  previoussensor:=reference.radialsensor-2;
  if previoussensor<0 then previoussensor:=NoOfChoppers-1;

  send2RS232(ReferenceNo,idref_RadSensor,PreviousSensor,Reference.AproStatus);
end;

{----------------------------------------------------------------------------}


procedure incr_outagecounter(ChopperNo: byte);
{increments the outage counter of ChopperNo when certain conditions are meet}

begin

  with Chopper[ChopperNo] do
  begin
    { outage flag is always set false as long as  }
    { the chopper has not achieved nominal speed; }
    { outage flag is set true, when chopper has   }
    { achieved nomspeed and actphase is at least  }
    { one time within gate window                 }

    with OutageCounter do
    begin
      if (status and stat_nomspeed) <> stat_nomspeed
      then released := false
      else  if  (status and stat_gate) = stat_gate
            then released := true;

      {incrementing the outage counter when outage }
      {flag is set and phase is out of gate        }

      {increment counters and set PhaseInGate flag}
      if    released
      then  if   ((status and stat_gate) <> stat_gate)
            then  Outgate:=outgate+1.0 else Ingate:=Ingate+1.0;

      {reset of all counters}
      if (Outgate>1e6) or (InGate>1e6) then outagecounters2zero;
    end;  {with outagecounter}
  end; {with chopper}

end; {procedure incr_outagecounter}

{----------------------------------------------------------------------------}

procedure book_chopper;
{ sets choppers 'online' or 'offline'}

const line_message = 18;   {line, where a message is displayed}
      col1 = 12;

var
  _timer          : integer;
  i,cursor      : byte;
  NoOnline        : byte;  {total number of online choppers}
  ch              : char;
  _online         : array[1..NoOfChoppers] of boolean;
  _input          : inputtype;

begin
  menuscreen('Establishing Communication to Choppers');

  textattr:=lightgray+16*Blue;
  gotoxy(col1,21);  write(chr(16),' use ',chr(24),chr(25),' to place the cursor');
  gotoxy(col1,22);  write(chr(16),' use space bar to change from ''online'' to ''offline'' and reverse');
  gotoxy(col1,23);  write(chr(16),' place cursor on ''continue'' and hit return key to continue');

  textattr:=lightgray+16*blue;
  gotoxy(col1,4); write('Please determine');
  gotoxy(col1,5); write('online and offline Choppers');
  textattr:=yellow+16*blue;
  gotoxy(col1,5);    write('Online');
  gotoxy(col1+11,5); write('Offline');


  _input  :=inprogress;
  _Timer := 4;
  NewTimerSecs(_timer,InputPeriod);


  {save online status to variable _online and}
  {count the current number of online choppers}
  NoOnline:=0;

  for i:=1 to NoOfChoppers do
  begin
    _online[i]:=chopper[i].online;
    if chopper[i].online then NoOnline:=NoOnline+1;  {total number of online choppers}
  end;

  {set cursor position}
  cursor:=1;

  repeat

    {display on- and off-line choppers}
    for i:=1 to NoOfChoppers do
    begin
      gotoxy(col1,7+i);
      if _online[i]
      then begin textattr:=black+16*cyan; write(chopper[i].name:8,'  online    ') end
      else begin textattr:=red  +16*cyan; write(chopper[i].name:8,'  offline   '); end;
    end;

    {display 'continue' button}
    gotoxy(col1,9+NoOfChoppers); textattr:=black+16*cyan; write('       continue     ');


    {highlight the cursor position}
    if cursor<=NoOfChoppers             {'chopper' button}
    then if _online[cursor] then begin
                                   textattr:=black+16*lightcyan;
                                   gotoxy(col1,7+cursor);
                                   write(chopper[cursor].name:8,'  online    ');
                                   gotoxy(col1,wherey)
                                 end
                            else begin
                                   textattr:=red+16*lightcyan;
                                   gotoxy(col1,7+cursor);
                                   write(chopper[cursor].name:8,'  offline   ');
                                   gotoxy(col1,wherey)
                                 end
    else begin                          {'continue' button}
           textattr:=black+16*lightcyan;
           gotoxy(col1,9+NoOfChoppers);
           write('       continue     ');
           gotoxy(col1,9+NoOfChoppers);
         end;


    repeat until keypressed or TimerExpired(_timer);

    if keypressed then
    begin
      ch:=readkey;

      {erase previous message}
      textattr:=lightgray+16*blue; gotoxy(col1,line_message); clreol;

      case ord(ch) of
           27 : _input:=cancelled;                            {esc key}
           13 : if cursor = NoOfChoppers+1                    {carriage return}
                then _input:=ok;                              {send button}
           32 : if cursor<NoOfChoppers+1 then                 {space bar}
                if _online[cursor] then begin
                                        if NoOnline>1         {at least one real chopper and}
                                                              {the ref chopper must be online}
                                        then begin
                                               _online[cursor]:=false;    {space bar}
                                               NoOnline:=NoOnline-1;
                                             end
                                        else begin
                                               textattr:=white+16*red;
                                               gotoxy(12,line_message);
                                               write('  at least one chopper must be online ! ');
                                             end;
                                      end
                                 else begin
                                        _online[cursor]:=true;
                                        NoOnline:=NoOnline+1;
                                      end;
            0 : begin
                  ch:=readkey;
                  case ord(ch) of
                     72 : if cursor >1 then cursor:=cursor-1;              {up arrow}
                     80 : if cursor <NoOfChoppers+1 then cursor:=cursor+1;  {down arrow}
                  end;
                end;
      end;
    end;

  until (_input=cancelled) or (_input=ok) or TimerExpired(_timer);



  if _input=ok then
  begin {set choppers on- and offline}

    for i:=1 to NoOfChoppers do
    with chopper[i] do
    begin
      if _online[i] then online:=true
                    else online:=false;
      DeviceOnline[i]:=online;
    end;
  end;

  DisplayDefaultScreen;

end; {proc book_chopper}

{----------------------------------------------------------------------------}

procedure set_coincidence;
{ sets coincidence counters active or passive and determines the    }
{ leading chopper (with respect to the coincidence counter) }

const line_message = 18;   {line, where a message is displayed}
      col1 =  4;
      col2 = 28;
      col3 = 48;

var
  _timer          : integer;
  i,cursor        : byte;
  ch              : char;
  NoActive        : byte;  {total number of active coincidence counters}
  _active         : array[1..NoOfChoppers] of boolean;
  _input          : inputtype;

  CommandWord      : word;
  Leader           : byte;
  CGateHW,CGateLW  : word;
  CDelayHW,CDelayLW: word;

{............................................................................}
procedure deletecomments;
begin
  textattr:=lightgray+16*blue;
  gotoxy(1,20); clreol;
  gotoxy(1,21); clreol;
  gotoxy(1,22); clreol;
  gotoxy(1,23); clreol;
  gotoxy(1,24); clreol;
end;
{............................................................................}


procedure InputOfCoincidenceCounters(var _input:inputtype);

var i:integer;

begin
  textattr:=lightgray+16*Blue;
  gotoxy(col1,21);  write(chr(16),' use ',chr(24),chr(25),' to place the cursor');
  gotoxy(col1,22);  write(chr(16),' use space bar to change from ''active'' to ''passive'' and reverse');
  gotoxy(col1,23);  write(chr(16),' place cursor on ''continue'' and hit return key to continue');

  textattr:=lightgray+16*blue;
  gotoxy(col1,4); write('Please determine');
  gotoxy(col1,5); write('active and passive');
  gotoxy(col1,6); write('coincidence counters');
  textattr:=yellow+16*blue;
  gotoxy(col1,5);    write('Active ');
  gotoxy(col1+11,5); write('Passive');

  {save status to variable _active}
  {and count the current number of active coincidence counters}
  NoActive:=0;

  for i:=1 to NoOfChoppers do
  begin
    _active[i]:=chopper[i].coinc_active;
    if chopper[i].coinc_active then NoActive:=NoActive+1;  {total number of online choppers}
  end;

  {set cursor onto continue button, modified 24Apr2006 }
  cursor:=NoOfChoppers+1;

  _input:=inprogress;

  repeat

    {display on- and off-line choppers}
    for i:=1 to NoOfChoppers do
    begin
      gotoxy(col1,7+i);
      if _active[i]
      then begin textattr:=blue +16*cyan; write(chopper[i].name:8,'  active    ') end
      else begin textattr:=red  +16*cyan; write(chopper[i].name:8,'  passive   '); end;
    end;

    {display 'continue' button}
    gotoxy(col1,9+NoOfChoppers); textattr:=blue+16*cyan; write('       continue     ');


    {highlight the cursor position}
    if cursor<=NoOfChoppers             {'chopper' button}
    then if _active[cursor] then begin
                                   textattr:=black+16*lightcyan;
                                   gotoxy(col1,7+cursor);
                                   write(chopper[cursor].name:8,'  active    ');
                                   gotoxy(col1+5,wherey)
                                 end
                            else begin
                                   textattr:=red+16*lightcyan;
                                   gotoxy(col1,7+cursor);
                                   write(chopper[cursor].name:8,'  passive   ');
                                   gotoxy(col1+5,wherey)
                                 end
    else begin                          {'continue' button}
           textattr:=black+16*lightcyan;
           gotoxy(col1,9+NoOfChoppers);
           write('       continue     ');
           gotoxy(col1+5,9+NoOfChoppers);
         end;


    repeat until keypressed or TimerExpired(_timer);

    if keypressed then
    begin
      ch:=readkey;

      {erase previous message}
      textattr:=lightgray+16*blue; gotoxy(col1,line_message); clreol;

      case ord(ch) of
           27 : _input:=cancelled;                            {esc key}
           13 : if cursor = NoOfChoppers+1                    {carriage return}
                then _input:=ok;                              {send button}
           32 : if cursor<NoOfChoppers+1 then                 {space bar}
                if _active[cursor] then begin
                                        if NoActive>1         {at least one real chopper and}
                                                              {the ref chopper must be online}
                                        then begin
                                               _active[cursor]:=false;    {space bar}
                                               NoActive:=NoActive-1;
                                             end
                                        else begin
                                               textattr:=white+16*red;
                                               gotoxy(12,line_message);
                                               write('  at least one chopper must be online ! ');
                                             end;
                                      end
                                 else begin
                                        _active[cursor]:=true;
                                        NoActive:=NoActive+1;
                                      end;
            0 : begin
                  ch:=readkey;
                  case ord(ch) of
                     72 : if cursor >1 then cursor:=cursor-1;              {up arrow}
                     80 : if cursor <NoOfChoppers+1 then cursor:=cursor+1;  {down arrow}
                  end;
                end;
      end;
    end;

  until (_input=cancelled) or (_input=ok) or TimerExpired(_timer);

  gotoxy(col1,9+NoOfChoppers); clreol; {remove 'continue' button}

  deletecomments;

end;

{............................................................................}

procedure InputOfLeadingChopper(var _input:inputtype);

var i:integer;

begin
  textattr:=lightgray+16*Blue;
  gotoxy(col1,21);  clreol; write(chr(16),' use ',chr(24),chr(25),' to place the cursor');
  gotoxy(col1,22);  clreol; write(chr(16),' hit return key to determine the leading chopper');

  textattr:=lightgray+16*blue;
  gotoxy(col2,4); write('Please determine');
  gotoxy(col2,5); write('the');
  textattr:=yellow +16*blue;
  gotoxy(col2,6); write('Leading Chopper');

  {search for the active counter with the lowest index: default leading chopper}
  if _active[reference.leadingchopper]=true
  then leader:=reference.leadingchopper
  else begin
         leader:=0;
         repeat leader:=leader+1;
         until _active[leader] or (leader>=NoOfChoppers);
       end;

  _input:=inprogress;

  repeat
    {output of active choppers, cursor position is highlighted}
    for i:=1 to NoOfChoppers do
    begin
      if _active[i] then
      begin
        gotoxy(col2,7+i);
        if i=leader then textattr:=black+16*lightcyan
                    else textattr:=blue +16*     cyan;
        write('       ',chopper[i].name,'       ');
      end;
    end;

    gotoxy(col2+5,7+leader);     {places cursor}

    repeat until keypressed or TimerExpired(_timer);
    if keypressed then
    begin
      ch:=readkey;
      case ord(ch) of
           27 : _input:=cancelled;
           13 : _input:=ok;
            0 : begin
                  ch:=readkey;
                  case ord(ch) of
                       80 : repeat              {down arrow}
                              if leader<NoOfChoppers
                              then leader:=leader+1 else leader:=1;
                            until _active[leader];
                       72 : repeat               {up arrow}
                              if leader>1
                              then leader:=leader-1
                              else leader:=NoOfChoppers;
                            until _active[leader];
                  end;
                end;
      end;
      { gotoxy(60,22); write('leading chopper:',leader);}
    end;
  until (_input=ok) or (_input=cancelled) or TimerExpired(_timer);

  DeleteComments;
end;

{............................................................................}

procedure InputOfCoincidenceDelay(var _input:inputtype);

var
  ch               : char;
  _string          : string;
  new_input,new_us : real;
  errorcode        : integer;

begin
  with Reference do
  if online then
  begin
    CDelayHW:=CoincDelay.HW;
    CDelayLW:=CoincDelay.LW;
  end;

  TextAttr:=LightGray+16*Blue;
  gotoxy(col1,21);  write(chr(16),' present delay of coincidence signal is : ',
                          coincidencetics2us(CDelayHW,CDelayLW):4:3,' us ');
  gotoxy(col1,22);  write(chr(16),' delays are limited to                  : ',
                           mincoincdelay:4:3,' ... ',maxcoincdelay:4:3,' us ');
  gotoxy(col1,23);  write(chr(16),' the resolution is                      : ',
                               coincidencetics2us(0,1):4:3,' us');

  textattr:=lightgray+16*blue;
  gotoxy(col3,4); write('Please determine the');
  gotoxy(col3,6); write('of the coincidence signal');
  textattr:=yellow +16*blue;
  gotoxy(col3,5); write('Delay');

  _string:= '';
  _input :=inprogress;

  repeat
    gotoxy(col3,8);
    textattr:=black+16*lightcyan;
    write('  ',_string:10,'   us '); gotoxy(wherex-6,wherey);

    repeat until keypressed or TimerExpired(_Timer);

    if keypressed then
    begin
      ch:=readkey;
      case ord(ch) of
        46,48..57 : _string:=_string+ch;                          {0..9 or .}
                8 : _string:=copy(_string,1,length(_string)-1);   {backspace}
               27 : _input:=cancelled;                            {esc key}
               13 : begin                                         {carriage return}
                      if length(_string)=0                        {no input}
                      then _input:=ok
                      else begin                                  {evaluation of string}
                       {$V-} val(_string,new_input,errorcode); {$V+}

                             if errorcode=0 then
                             begin
                               new_us  :=new_input;
                               if  (new_us >= MinCoincDelay)
                               and (new_us <= MaxCoincDelay)
                               then begin
                                      us2coincidencedata(new_us,CDelayHW,CDelayLW);
                                      _input:=ok;
                                    end;
                             end;
                           end;

                      _string:='';
                    end;
      end;  {case of ord(ch)}
    end;  {if keypressed}

  until (_input=ok) or (_input=cancelled) or TimerExpired(_Timer);

  DeleteComments
end; {InputOfCoincidenceDelay}

{............................................................................}

procedure InputOfCoincidenceGate(var _input:inputtype);

var
  ch               : char;
  _string          : string;
  new_input,new_us : real;
  errorcode        : integer;

begin
  with Reference do
  if online then
  begin
    CGateHW:=0;
    CGateLW:=reference.gatewidth; {old gate of coincidence counter}
  end;

  TextAttr:=LightGray+16*Blue;
  gotoxy(col1,21);  write(chr(16),' present coincidence gate width is: ',coincidencetics2us(CGateHW,CGateLW):4:3,' us ');
  gotoxy(col1,22);  write(chr(16),' gate widths are limited to       : ',
                           degree2seconds(mingate,chopper[leader].nomspeed)*1e6:4:3,' ... ',
                           degree2seconds(maxgate,chopper[leader].nomspeed)*1e6:4:3,' us');
  gotoxy(col1,23);  write(chr(16),' the resolution is                : ',
                           coincidencetics2us(0,1):4:3,' us');


  textattr:=lightgray+16*blue;
  gotoxy(col3,12); write('Please determine the');
  gotoxy(col3,14); write('of the coincidence signal');
  textattr:=yellow +16*blue;
  gotoxy(col3,13); write('Gate Width');



  _string:= '';
  _input :=inprogress;

  repeat
    with reference do
    begin
      gotoxy(col3,16);
      textattr:=black+16*lightcyan;
      write('  ',_string:10,'   us '); gotoxy(wherex-6,wherey);
    end;

    repeat until keypressed or TimerExpired(_Timer);

    if keypressed then
    begin
      ch:=readkey;
      case ord(ch) of
        46,48..57 : _string:=_string+ch;                          {0..9 or .}
                8 : _string:=copy(_string,1,length(_string)-1);   {backspace}
               27 : _input:=cancelled;                            {esc key}
               13 : begin                                         {carriage return}
                      if length(_string)=0                        {no input}
                      then _input:=ok
                      else begin                                  {evaluation of string}
                       {$V-} val(_string,new_input,errorcode); {$V+}

                             if errorcode=0 then
                             begin
                               new_us  :=new_input;
                               if  (new_us >=degree2seconds(mingate,chopper[leader].nomspeed)*1e6)
                               and (new_us <=degree2seconds(maxgate,chopper[leader].nomspeed)*1e6)
                               then begin
                                      us2coincidencedata(new_us,CGateHW,CGateLW);
                                      _input:=ok;
                                    end;
                             end;
                           end;

                      _string:='';
                    end;
      end;  {case of ord(ch)}
    end;  {if keypressed}

  until (_input=ok) or (_input=cancelled) or TimerExpired(_Timer);

  DeleteComments;
end; {InputOfCoincidenceDelay}

{............................................................................}

procedure TransmissionOfCommandWord;

var i: integer;

begin

  {initialize CommandWord: all bits = 1}
  CommandWord:=$FFFF;

  {high byte determines the active (bit=0) and passive (bit=1) counters}

  {reference electronics is always online: set the corresponding bit to zero}
  CommandWord:=CommandWord-(1 shl (ReferenceNo+8));

  {if a counter is active then the corresponding bit must be zero}
  for i:=1 to NoOfChoppers do
  if _active[i] then CommandWord:=CommandWord-(1 shl (i+8));

  {low byte determines leading chopper, whose bit must be zero}
  CommandWord:=CommandWord-(1 shl leader);

  {then: send the commandword to the reference chopper}
  send2RS232(ReferenceNo,idref_command,CommandWord,reference.AproStatus);
  delay(200);

end;

{............................................................................}

procedure TransmissionOfCoincidenceGate;
begin
  with reference do
  begin
    Send2RS232(ReferenceNo,idref_cgate,CGateLW,AproStatus);   {lowword}
    delay(200);
  end;
end;

{............................................................................}

procedure TransmissionOfCoincidenceDelay;
begin
  with reference do
  begin
    Send2RS232(ReferenceNo,idref_cdelayLW,CDelayLW,AproStatus);   {lowword}
    delay(200);
    Send2RS232(ReferenceNo,idref_cdelayHW,CDelayHW,AproStatus);   {highword}
    delay(200);
  end;
end;

{............................................................................}

begin
  menuscreen('Parameters of Coincidence Counters');

  textattr:=lightgray+16*blue; writeline(19);

  _input  :=inprogress;
  _Timer  := 4;
  NewTimerSecs(_timer,InputPeriod);


  InputOfCoincidenceCounters(_input);
  if _input=ok then
  begin
    InputOfLeadingChopper(_input);
    if (_input=ok) then
    begin
      InputOfCoincidenceDelay(_input);
      if _input=ok then
      begin
        InputofCoincidenceGate(_input);
        if _input=ok then
        begin
          DeleteComments;
          gotoxy(20,21); write('Data Transmission in Progress ... ');
          TransmissionOfCommandWord;
          TransmissionOfCoincidenceDelay;
          TransmissionOfCoincidenceGate;
        end;
      end;
    end;



  end;


  DisplayDefaultScreen;

end; {proc mask_coincidence}

{----------------------------------------------------------------------------}



procedure display_constants;
{displays all constants (limits etc..) which are used in this program}

{???}

const
  col=5;

var
  _timer     : integer;
  ch         : char;

begin
  menuscreen('list of constants');
  textattr:=lightgray+16*Blue;

  gotoxy(col,4);
  write('quartz freqency      = ',f_quartz/1e6:10:3,' MHz');


  gotoxy(col,6);
  write('mag bearing speed    = ',mbspeed:10:3,' rpm');

  gotoxy(col,7);
  write('operational speeds   = ',MinSpeed:1,' ... ',
                                  MaxSpeed:1,' rpm');

  gotoxy(col,8);
  write('max numerator   = ',MaxNumerator:1,
     ',  max denominator = ',MaxDenominator:1);

  gotoxy(col,9);
  write('speed limit          = ',SpeedLimit:1,' rpm ');

  gotoxy(col,11);
  write('azvoltage limit      = ',az_limit:10:3,' V');

  _Timer := 4;
  NewTimerSecs(_timer,InputPeriod);
  repeat until keypressed or TimerExpired(_timer);

  if keypressed then ch:=readkey;

  DisplayDefaultScreen;

end;
{----------------------------------------------------------------------------}

procedure display_menu;
{displays the menu screen}

const NoOfItems=11;

var
  _timer     : integer;
  k          : byte;
  ch         : char;
  _input     : inputtype;

begin
  menuscreen('Menu');

  textattr:=lightgray+16*Blue;

  gotoxy(20,16);  write(chr(16),' use ',chr(24),chr(25),' to place the cursor');
  gotoxy(20,17);  write(chr(16),' hit <enter> key to select the highlighted item');

  writeline(19);
  gotoxy(13,21);  write('(',chr(175),')  to return to default settings:');
  gotoxy(13,22);  write('     press <enter> or <esc> key when the main screen is displayed');

  _input:=inprogress;
  k:=0;
  _Timer := 4;
  NewTimerSecs(_timer,InputPeriod);

  repeat
    textattr:=Blue+16*Cyan;
    gotoxy(20, 3);  write('  return to program                        ');
    gotoxy(20, 4);  write('  display status of choppers             ',chr(16),' ');
    gotoxy(20, 5);  write('  display data of reference electronics  ',chr(16),' ');
    gotoxy(20, 6);  write('  display status of serial interfaces    ',chr(16),' ');
    gotoxy(20, 7);  write('  display measured phase distribution    ',chr(16),' ');
    gotoxy(20, 8);  write('  select radial sensor                   ',chr(16),' ');
    gotoxy(20, 9);  write('  set parameters of coincidence counters ',chr(16),' ');
    gotoxy(20,10);  write(chr(175),' omit data conversion                     ');
    gotoxy(20,11);  write(chr(175),' display phases in usec                   ');
    gotoxy(20,12);  write(chr(175),' display communication to choppers        ');
    gotoxy(20,13);  write(chr(175),' display communication to host            ');


    textattr:=Black+16*LightCyan;

    gotoxy(20,k+3);
    case k of
      0 :  write('  return to program                        ');
      1 :  write('  display status of choppers             ',chr(16),' ');
      2 :  write('  display data of reference electronics  ',chr(16),' ');
      3 :  write('  display status of serial interfaces    ',chr(16),' ');
      4 :  write('  display measured phase distribution    ',chr(16),' ');
      5 :  write('  select radial sensor                   ',chr(16),' ');
      6 :  write('  set parameters of coincidence counters ',chr(16),' ');
      7 :  write(chr(175),' omit data conversion                     ');
      8 :  write(chr(175),' display phases in usec                   ');
      9  :  write(chr(175),' display communication to choppers        ');
     10  :  write(chr(175),' display communication to host            ');
    end; {case of}

    gotoxy(wherex-41,wherey);

    repeat until keypressed or TimerExpired(_timer);

    if keypressed then
    begin
      ch:=readkey;
      case ord(ch) of
           27 : begin _input:=cancelled; k:=0; end;  {esc key}
           13 : _input:=ok;                          {carriage return}
           32 : k:=(k+1) mod NoOfItems;              {space bar}
            0 : begin
                  ch:=readkey;
                  case ord(ch) of
                     72,75 : k:=(k+NoOfItems-1) mod NoOfItems; {up/left   -arrow key}
                     77,80 : k:=(k+1) mod NoOfItems;           {down/right-arrow key}
                  end;
                end;
      end;
    end;

  until (_input=ok) or (_input=cancelled) or TimerExpired(_timer);


  if _input=ok then
  case k of
       0:  {do nothing};
       1:  display_ChopperStatus;
       2:  display_Reference;
       3:  display_AProStatus;
       4:  display_graphics;
       5:  select_radialsensor;
       6:  set_coincidence;
       7:  Convert_Flag  :=false;
       8:  Phaseinus_Flag:=true;
       9:  begin textattr:=black+16*lightgray; clrscr; DataHost_Flag:=false; DataChopper_Flag:=true;  end;
      10:  begin textattr:=black+16*lightgray; clrscr; DataHost_Flag:=true;  DataChopper_Flag:=false; end;
  end; {case of}

  if not (DataChopper_Flag or DataHost_Flag) then DisplayDefaultScreen;

end; {proc display_menu}

{----------------------------------------------------------------------------}

{???????}
procedure set_baudrate;

var InitStatus  : word;
    __completestring : string;
    __status : InputType;
    errorcode : integer;
    __real   : real;
    _timer   : integer;
    __ch       : char;
    NewBaudRate : real;
    Flags : TSerialFlags;

  {........................................................}

  procedure cancel_program(device:string;ComName:string);

  begin
    if comname=comnamechopper then window(10,12,70,20)
                              else window(10, 3,70,11);

    textattr:=white+16*black; clrscr;
    gotoxy( 2,2);   write('Fatal Error after ''InitPort''');
    gotoxy( 2,4);   write('ComPort to ',device,' has been set to : ',ComName);
    { gotoxy( 2,6);   write('Error ',InitStatus,': ',statusstr(InitStatus)); }
    gotoxy(12,9);   write('hit <CR> to quit program!');
    readln;
    halt;
  end;

  {........................................................}


begin
  menuscreen('Baudrate');

  textattr:=lightgray+16*blue;

  gotoxy(5,4); write('baudrate to CHOPPER CONTROLLERS is set to : ',baudrate2chopper);
  gotoxy(5,5); write('baudrate to HOST                is set to : ');
  if host.online then write(baudrate2host) else write('HOST is OFFLINE!');


  {display comments and request for input}

  TextAttr:=LightGray+16*Blue;
  writeline(21);

  TextAttr:= Yellow+16*Blue;
  gotoxy(5,8);  write('please enter the baudrate to CHOPPER CONTROLLERS : ');


  {initialize input string and status}
  __completestring := '';
  __status := inprogress;
  NewBaudRate:=BaudRAte2Chopper;
  _Timer := 4;
  NewTimerSecs(_timer,InputPeriod);

  {input of reference speed}
  repeat

    gotoxy(57, 8);   clreol;   write(__completestring);
    repeat until keypressed or TimerExpired(_Timer);
    if keypressed then
    begin
      __ch:=readkey;
      case ord(__ch) of
      {input of 0..9 or decimal point}
       46,48..57 : __completestring:=__completestring+__ch;
       {backspace}
               8 : __completestring:=copy(__completestring,1,length(__completestring)-1);
       {esc key}
              27 : __status:=cancelled;
       {carriage return}
              13 : if length(__completestring)=0                   {no input}
                   then begin
                          __status:=ok;
                          write(NewBaudRate:1:0);
                        end
                   else begin
                 {$V-}    val(__completestring,__real,errorcode);    {$V+}
                          if  (errorcode=0)
                          then begin
                                 NewBaudRate := __real;
                                 __status    := ok;
                               end
                          else begin
                                  __completestring:='';
                               end;
                        end;
      end;   {case of ord(ch)}
    end;

  until (__status=ok) or (__status=cancelled) or TimerExpired(_Timer);


  if __status=ok then
  begin
    {close the serial port of choppers}
    delay(delay_beforedone);
    SerClose(ComPortChopper);
    delay(delay_afterdone);
    delay(delay_afterdone);

    BaudRate2Chopper:=round(NewBaudRate);

    ComPortChopper := SerOpen(ComNameChopper);
    Flags := [ ];
    SerSetParams(ComPortChopper, BaudRate2Chopper,8,NoneParity,1,Flags);
    delay(delay_afterinit);

    InitStatus:=0; { Everything OK? }

    {check interface status of chopper port}
    if InitStatus<>0 then cancel_program('Choppers',ComNameChopper);

  end;

  displaydefaultscreen;

end;
{----------------------------------------------------------------------------}

procedure check_keyboard;
{checks keyboard entries and interrupts the program if required}

var
  ch : char;
  i  : byte;

begin

  ch:=readkey;


  case ord(ch) of
       13,27 : begin   {CR or esc-key resets all flags, except for the end_flag}
                 DataChopper_Flag :=false; {no data stream output}
                 DataHost_Flag    :=false;
                 Convert_Flag     :=true;  {convert incoming data to phys. units}
                 PhaseInus_Flag   :=false; {display phases in degrees}
                 DisplayDefaultScreen;
               end;
                 {1,2,3,...7 sets the radialsensor}
          49 : send2RS232(ReferenceNo,idref_RadSensor,0,Reference.AproStatus);
          50 : send2RS232(ReferenceNo,idref_RadSensor,1,Reference.AproStatus);
          51 : send2RS232(ReferenceNo,idref_RadSensor,2,Reference.AproStatus);
          52 : send2RS232(ReferenceNo,idref_RadSensor,3,Reference.AproStatus);
          53 : send2RS232(ReferenceNo,idref_RadSensor,4,Reference.AproStatus);
          54 : send2RS232(ReferenceNo,idref_RadSensor,5,Reference.AproStatus);
          55 : send2RS232(ReferenceNo,idref_RadSensor,6,Reference.AproStatus);
  end;

  if ord(ch)=0 then
  begin
    ch:=readkey;
    case ord(ch) of
        code_speed   :  set_speed;                  {various function keys}
        code_phase   :  set_phase;                  {  "  }
        code_gate    :  set_gate;                   {  "  }
        code_command :  transmit_command;           {  "  }
        code_outage  :  reset_outage;               {  "  }
        code_period  :  set_StatisticsPeriod;       {  "  }
        code_menu    :  display_menu;               {alt m: menu}
        code_graphic :  display_graphics;           {alt g: bar graph}
        code_ref     :  display_reference;          {alt v: status of reference electronics}
        code_CStatus :  display_ChopperStatus;      {alt a: status of slave choppers}
        code_AStatus :  display_AProStatus;         {alt e: asyncstatus}
        code_stop    :  for i:=1 to NoOfChoppers do {alt s: stops all online choppers}
                        begin
                          send2RS232(i,id_command,com_Stop,chopper[i].AproStatus);
                          delay(165); {????}
                        end;
        code_unit    :  begin                       {alt u: unit conversion}
                          Convert_Flag:=false;
                          DisplayDefaultScreen;
                        end;
        code_book     : book_chopper;
        {code_constants: display_constants;}
        code_coincidence : set_coincidence;
        code_data     : begin
                          DataChopper_Flag :=true;       {alt d: data stream output}
                          DataHost_Flag    :=false;
                          textattr:=black+16*lightgray;
                          clrscr;
                        end;
        code_host     : begin
                          DataChopper_Flag :=false;       {alt h: host communication}
                          DataHost_Flag    :=true;
                          textattr:=black+16*lightgray;
                          clrscr;
                        end;
        code_Phaseinus: begin                       {alt t: phase output in us}
                          Phaseinus_Flag:=true;
                          DisplayDefaultScreen;
                        end;
        code_end     :  End_Flag:=true;       {ctrl end: program termination}

        code_update  :  set_DataUpdatePeriod;

                77   :  next_radialsensor;
                75   :  previous_radialsensor;
{????}         { 45   :  set_baudrate; }

                 1   :

    end;  {case of}
  end;
end; {proc check_keyboard}

{----------------------------------------------------------------------------}

function Status_Changed(ChopperNo:byte):boolean;
{ compares old and new chopper status and releases an  }
{ extra log file entry when chopper status has changed }

var
  StatDiff       : integer;

begin

  with Chopper[ChopperNo] do
  if   (status<>oldstatus) then       {chopper status changed}
  begin
    if status>=oldstatus
    then StatDiff:=status-oldstatus else StatDiff:=oldstatus-status;

    if   (StatDiff <> stat_gate)       {but difference <> gatestatus}
    and  (StatDiff <> stat_statpos)    {and difference <> OpenPos}
    then Status_Changed:=true
    else Status_Changed:=false;
  end
  else Status_Changed:=false;

end; {proc status_changed}

{----------------------------------------------------------------------------}

procedure save_phase(ChopperNo:byte);
{stores actual phase value to ActPhaseFile for later phase statistics}

var
  phase: longint;

begin

  phase:= Chopper[ChopperNo].ActPhase.HW*65536
         +Chopper[ChopperNo].ActPhase.LW;

  write(chopper[chopperno].ActPhaseFile,phase);

end; {proc save_phase}

{----------------------------------------------------------------------------}

procedure check_safety(ChopperNo:byte);
{checks various safety features of the choppers}
{ !!!  THIS PROCEDURE MUST NOT BE ALTERED  !!!}

begin

{ OverSpeed Control : checks wether the actual   }
{ speed is beyond the threshold value 'speedlimit' }

  with chopper[ChopperNo] do
  begin
    if (ActSpeed>speedlimit) and (OldSpeed>speedlimit) then
    {actual and previous actual speed beyond speedlimit}
    begin
      {switch drive off (stop function may possibly affected by controller errors)}
      send2RS232(ChopperNo,id_command,com_driveOFF,AproStatus);
      if LogFileOk then Data2LogFile(ChopperNo,'*** v > speedlimit: drive intentially switched off!');
      TextAttr:=white+16*red;
      gotoxy(1,line_error);
      write(copy(time2string,1,8),' ≥ ',Name,' ≥ v > ',speedlimit:1:0,' rpm ≥ drive switched off');
      clreol;
    end;

{ magnetic bearing control : checks wether magnetic }
{ bearing is off AND speed is beyond MB speedlimit  }

    if   ((status and stat_MBon) <> stat_MBon)     {    magnetic bearing switched OFF}
    and  ( ActSpeed > mbspeed )                    {AND chopper speed > mb-speedlimit}
    then if   ((Oldstatus and stat_MBon) <> stat_MBon) {failure already occured before}
         and  ( OldSpeed > mbspeed )
         then begin
                {sending a stop command to the chopper}
                send2RS232(ChopperNo,id_command,com_Stop,AproStatus);
                if LogFileOK then Data2LogFile(ChopperNo,'***  bearing failed: stop command sent off!');
                TextAttr:=white+16*red;
                gotoxy(1,line_error);
                write(copy(time2string,1,8),' ≥ ',Name,' ≥ bearing failed: stop-command sent off');
                clreol;
              end;



{ autozero voltage control : checks whether the AZ voltage    }
{ of the magnetic bearing is beyond threshold value 'az_limit'}

    if    ((abs(Data2AZVolt(AZVoltage)) > az_limit)       {AZV beyond limit}
    and   ( ActSpeed > mbspeed ))                         {and speed > mbspeed}
    then if  ((abs(Data2AZVolt(OldAZVoltage)) > az_limit) {failure already occured befor}
         and ( OldSpeed > mbspeed ))
         then
         begin
           {sending a stop command to the chopper}
           send2RS232(ChopperNo,id_command,com_Stop,AproStatus);
           if LogFileOK then Data2LogFile(ChopperNo,'*** az voltage off limit: stop-command sent off!');
           TextAttr:=white+16*red;
           gotoxy(1,line_error);
           write(copy(time2string,1,8),' ≥ ',Name,' ≥ az voltage > ',az_limit:2:1,
                 'V : stop-command sent off');
           clreol;
         end;

    if ((status and stat_speedoverflow) = stat_speedoverflow) then
    begin
      if LogFileOK then Data2LogFile(ChopperNo,'*** controller reports: speed limit exceeded');
      TextAttr:=white+16*red;
      gotoxy(1,line_error); clreol;
      write(copy(time2string,1,8),' ≥ ',Name,' ≥ controller reports: speed limit exceeded');
    end;

    if ((status and stat_BearingFailed) = stat_BearingFailed) then
    begin
      if LogFileOK then Data2LogFile(ChopperNo,'*** controller reports: bearing failed');
      TextAttr:=white+16*red;
      gotoxy(1,line_error); clreol;
      write(copy(time2string,1,8),' ≥ ',Name,' ≥ controller reports: bearing failed');
    end;

    if ((status and stat_AZVoverflow)   = stat_AZVoverflow) then
    begin
      if LogFileOK then Data2LogFile(ChopperNo,'*** controller reports: autozero-voltage too high');
      TextAttr:=white+16*red;
      gotoxy(1,line_error); clreol;
      write(copy(time2string,1,8),' ≥ ',Name,' ≥ controller reports: autozero-voltage too high');
    end;


  end;  {with chopper[chopperno]}

end;   {safety_check}


{----------------------------------------------------------------------------}

procedure compare_ratio_delay;
{this procedure compares the data of the reference electronics with the data}
{of the online choppers. The denominators of the ratios and the delays (phases) must}
{be the same. If not, then the data stored at the reference will be transmitted}
{to the chopper(s)}

var
  chopperno    : byte;
  id_LW, id_HW : char;
  equal        : boolean;
  denominator  : word;

begin

  for chopperno:=1 to NoOfChoppers do
  with chopper[chopperno] do
  if online then
  begin
    {real chopper: denominator is located in two lsb of ratio}
    denominator:=ratio and $FF;
    {to compare with reference: the denominator must be stored to two msb of highword}
    denominator:=denominator shl 8;

    equal:= (reference.nomphase[chopperno].HW = nomphase.HW + denominator ) and
            (reference.nomphase[chopperno].LW = nomphase.LW);


    if not equal then
    begin
      case chopperno of
           1 :  begin id_LW:=idref_phaseLW1;  id_HW:=idref_phaseHW1;  end;
           2 :  begin id_LW:=idref_phaseLW2;  id_HW:=idref_phaseHW2;  end;
           3 :  begin id_LW:=idref_phaseLW3;  id_HW:=idref_phaseHW3;  end;
           4 :  begin id_LW:=idref_phaseLW4;  id_HW:=idref_phaseHW4;  end;
           5 :  begin id_LW:=idref_phaseLW5;  id_HW:=idref_phaseHW5;  end;
           6:   begin id_LW:=idref_phaseLW6;  id_HW:=idref_phaseHW6;  end;
           7:   begin id_LW:=idref_phaseLW7;  id_HW:=idref_phaseHW7;  end;
      end;

      send2RS232(ReferenceNo,id_LW,NomPhase.LW            ,Reference.AproStatus);
      send2RS232(ReferenceNo,id_HW,NomPhase.HW+denominator,Reference.AproStatus);
    end;

  end;


end;

{----------------------------------------------------------------------------}

procedure openlogfile(var ok:boolean);
{opens the logfile L_Date.log for logfile entries}
var
  actdirectory  : string;    {actual directory}

begin

  {$I-}                      {compiler command: switch off automatic check}
  getdir(0,actdirectory);
  assign(logfile,actdirectory+'/Logfiles/L_'+LogfileDate+'.log');
  append(logfile);

  case ioresult of
           0 : ok:=true;            {ok}
           2 : begin
                 rewrite(logfile);  {file not found -> create logfile and open it}
                 ok:=(ioresult=0);
               end;
          else ok:=false;         {serious error}
  end;
  {$I+}                       {compiler command: switch on automatic check}



  if not ok then
  begin
    gotoxy(1,line_error); clreol;
    write(copy(time2string,1,8),' ≥ warning: failed to create logfile, data storage impossible');
  end;

end;  {proc openlogfile}

{----------------------------------------------------------------------------}

procedure OpenPhaseFiles(var ok:boolean);
{assigns and opens the phase-files for read and write operations}
{a warning is displayed when phase files are not ready and the var}
{ok is set false}

var  ChopperNo     : byte;      {chopper number}
     actdirectory  : string;    {actual directory}
     FileNumber    : string;

begin
  ok:=true;

  {$I-}                     {compiler command: switch off automatic check}
  getdir(0,ActDirectory);

  if ioresult<>0 then ok:=false;

  ChopperNo:=1; {chopper 1}

  while ok and (ChopperNo<=NoOfChoppers) do
  begin
    str(ChopperNo,FileNumber);
    assign (chopper[ChopperNo].ActPhaseFile,ActDirectory+'/Phase'+FileNumber+'.Dat');
    rewrite(chopper[ChopperNo].ActPhaseFile);
    if ioresult<>0 then ok:=false;
    ChopperNo:=ChopperNo+1;
  end;

  {$I+}                      {compiler command: switch on automatic check}

  if not ok then
  begin
    writeln;
    writeln('warning: getdir(0,actdirectory) failed while ');
    writeln(' assigning files for storage of actual phases');
    writeln('          hit <CR> to continue');
    readln;
  end;

end;

{----------------------------------------------------------------------------}

procedure InitializeVariables;
{initializes all chopper variables}

var p,q : integer;

begin
  {radialsensor}
  reference.RadialSensor:=1;

  {Names of real Choppers}
  chopper[1].name:='1';
  chopper[2].name:='2';
  chopper[3].name:='3';
  chopper[4].name:='4';
  chopper[5].name:='5';
  chopper[6].name:='6';
  chopper[7].name:='7';

  for p:=0 to NoOfChoppers do DeviceOnline[p]:=true; {all devices incl ref are online}

  {initialization of chopper parameters}
  for p:=1 to NoOfChoppers do
  with chopper[p] do
  begin
    DataBlock  := '';
    Command    :=9999;
    Status     := 0;        {reset system status}
    OldStatus  := 0;
    OldSpeed   := 0;

    with AproStatus do
    begin
      putstatus  :=999;
      getstatus  :=999;
    end;

    online       :=true;      {default = all choppers online}
    coinc_active :=true;

    with outagecounter do
    begin
      InGate   := 0;        {reset 'inside gate' counter}
      Outgate  := 0;        {reset 'outside gate' counter}
      released := false;    {do not release counters}
    end;

    with statistics do             {reset statistics data}
    begin
      statphase:=    0;
      mean     :=  0.0;
      dev      :=  0.0;
      min      :=    0;
      max      :=    0;
      statspeed:=    0;
      for q:=1 to 80 do bar[q]:=0;
    end;

  end; {for p:=}


  reference.LeadingChopper:=1;   {chopper 1 is the default leading chopper}

  CoincidenceStatus  :=0;


  {initialization of reference}
  with reference do
  begin
    online      :=true;      {reference MUST be online}
    name        :='Ref';
    DataBlock   :='';
    Radialsensor:=1;
    with AproStatus do
    begin
      PutStatus   :=999;
      GetStatus   :=999;
    end;
    Command     :=9999;      {command word}
  end;

  {initialization of host computer}
  with host do
  begin
    with AproStatus do
    begin
      getstatus := 999;
      putstatus := 999 ;
    end;
    datablock := '';
    name      := 'Host';
  end;


  Convert_Flag    :=true;                      {convert data to physical units}
  PhaseInus_Flag  :=false;
  End_Flag        :=false;                     {no program end}
  DataChopper_Flag:=false;                     {no data stream output on screen}
  DataHost_Flag   :=false;

end;

{----------------------------------------------------------------------------}

{new dec 2005 }

procedure InitializeHostCommunication;
begin
  {Initialize global vars}
  host_cmd_status := cst_waiting;
  host_cmd_buffer:='';
  host_cmd := '';
end;

{----------------------------------------------------------------------------}

procedure InitializeTimers;
begin
  {initialize timers}
  DataUpdateTimer := 1;
  StatisticsTimer := 2;
  LogfileTimer    := 3;
  NewTimerSecs(StatisticsTimer,StatisticsPeriod);
  NewTimer    (DataUpDateTimer,DataUpDatePeriod);
  NewTimer    (   LogFileTimer,   LogFilePeriod);
end;

{----------------------------------------------------------------------------}
{----------------------------------------------------------------------------}
{----------------------------------------------------------------------------}


{
⁄ƒƒƒƒƒƒƒƒƒƒƒƒƒƒƒƒƒƒƒƒƒƒƒƒƒƒƒƒƒƒƒƒƒƒƒƒƒƒƒƒƒƒƒƒƒƒƒƒƒƒƒƒƒƒƒƒƒƒƒƒƒƒƒƒƒƒƒƒƒƒƒƒƒƒƒƒø
≥                                                                            ≥
≥                           MAIN PROGRAM                                     ≥
≥                                                                            ≥
¿ƒƒƒƒƒƒƒƒƒƒƒƒƒƒƒƒƒƒƒƒƒƒƒƒƒƒƒƒƒƒƒƒƒƒƒƒƒƒƒƒƒƒƒƒƒƒƒƒƒƒƒƒƒƒƒƒƒƒƒƒƒƒƒƒƒƒƒƒƒƒƒƒƒƒƒƒŸ
}

begin  { with main program }

  {initialize all variables at the program start}
  InitializeVariables;


  {initialize all timers and calibrate timing}
  CalibrateTimer;
  InitializeTimers;

  {assign the serial ports com1 and com2 to choppers and host computer}
  AssignComport;

  {display the default output screen}
  DisplayDefaultScreen;

  {set up files for storing of logfiles and actual phase values}
  OldLogfileDate:=LogFileDate;

  OpenLogfile   (LogFileOK);
  OpenPhasefiles(PhaseFilesOK);

  if   LogFileOK
  then begin
         writeln(Logfile,'**************************************************');
         writeln(logfile,'program initiated '+date2string+' at '+time2string);
         writeln(Logfile,'**************************************************');
         writeln;
       end;

{    ⁄ƒƒƒƒƒƒƒƒƒƒƒƒƒƒƒƒƒƒƒƒƒƒƒƒƒƒƒƒƒƒƒƒƒƒƒø   }
{    ≥        main program loop          ≥   }
{    ¿ƒƒƒƒƒƒƒƒƒƒƒƒƒƒƒƒƒƒƒƒƒƒƒƒƒƒƒƒƒƒƒƒƒƒƒŸ   }


  {start the loop with first device = reference }
  DeviceNo:=0;

  repeat

    {check on keyboard inputs}
    if KeyPressed then Check_Keyboard;

    {request chopper data from ÊC when Timer is expired}
    if TimerExpired(DataUpDateTimer) then
    begin
      {restart ScreenUpDateTimer}
      NewTimer(DataUpDateTimer,DataUpDatePeriod);

      {timestamp}
      if not(datachopper_flag or datahost_flag) then
      begin
        gotoxy(73, 1); TextAttr:=Black+16*LightGray; write(copy(time2string,1,8));
      end;


      {real choppers}
      if  (DeviceNo>0)
      and (DeviceNo<=NoOfChoppers) then  {it is not the reference or the host}
      with chopper[DeviceNo] do
      begin
        if not (datachopper_flag or datahost_flag) then
        begin
          {display name at lower left corner of screen}
          gotoxy(2,25); textattr:=black+16*lightgray;
          write(name,'    ');
        end;

        {request data of chopper}
        get_block(DeviceNo,DataBlock,AproStatus);

        {display status of serial interface}
        if   not (datachopper_flag or datahost_flag)
        then display_ChopperInterface(DeviceNo);

        { ecOK = 0 }
        if AproStatus.GetStatus=0 then    {data transmission successfull!}
        begin
          decode_datablock(DataBlock);   {decode the new block of data }

          if not (datachopper_flag or datahost_flag) {display decoded chopper data on screen}
          then display_chopperData(DeviceNo);

          check_safety(DeviceNo);        {check on safe operating conditions}

          if status_changed(DeviceNo)    {check status  }
          and  LogFileOK
          then data2LogFile(DeviceNo,'status changed');     {and release logfile if changed}

          if PhaseFilesOK then save_phase(DeviceNo);        {save actual phase for statistical evaluation}
          incr_outagecounter(DeviceNo);                     {increment the OutageCounter}
        end;                          {if getstatus=OK}

      end;                          {with chopper[..] do}



      {reference electronics}
      if  (DeviceNo=0) and Reference.Online then
      with Reference do
      begin
        if not (datachopper_flag or datahost_flag) then
        begin
          gotoxy(2,25); textattr:=black+16*lightgray;  write(name,'    ');
        end;
        {request data of reference electronics}
        get_block(ReferenceNo,DataBlock,AproStatus);
        {if data transmission successfull}
        if AproStatus.GetStatus=0 then
        begin
          {decode the new block of data }
          decode_datablock(DataBlock);
          {check if data of reference correspond to data of choppers}
          compare_ratio_delay;
        end;
      end; {with reference}



      {host computer}
      if Host.Online then
      with host do
      begin
        if not (datachopper_flag or datahost_flag) then
        begin
          gotoxy(2,25); textattr:=black+16*lightgray;  write(name,'    ');
        end;

        {send and receive data from HOST}
        HostCommunication(DataBlock,AproStatus); {receive data from host}

      end;

      {increment device number ... until device is online}
      repeat  DeviceNo:=(DeviceNo+1) mod (NoOfChoppers+1);
      until   DeviceOnline[DeviceNo];

    end; {if DataUpdateTimer is expired}


    {do phase statistics when statistics timer expired}
    if TimerExpired(StatisticsTimer) then
    begin
      {reset StatisticsTimer}
      NewTimerSecs(StatisticsTimer,StatisticsPeriod);
      {calculate mean & standard deviation}
      for p:=1 to NoOfChoppers do
      with chopper[p] do if Online and PhaseFilesOK then Calculate_Mean(p,statistics);
    end;



    {execute a logfile entry when LogFileTimer is expired}
    if TimerExpired(LogFileTimer) then
    begin
      NewTimerSecs(LogFileTimer,LogFilePeriod); {reset LogFileTimer}
      for p:=1 to NoOfChoppers do
      if chopper[p].online and LogFileOK then Data2Logfile(p,'periodical entry');       {make a logfile entry}
    end;


    {assign a new logfile every other day}
    if (OldLogfileDate<>LogFileDate) then
    begin
      close(logFile);
      OpenLogFile(LogFileOK);
      OldLogfileDate:=LogFileDate;
    end;


  until End_Flag;   {terminates the main loop of the program}


{
⁄ƒƒƒƒƒƒƒƒƒƒƒƒƒƒƒƒƒƒƒƒƒƒƒƒƒƒƒƒƒƒƒƒƒƒƒø
≥         PROGRAM END               ≥
¿ƒƒƒƒƒƒƒƒƒƒƒƒƒƒƒƒƒƒƒƒƒƒƒƒƒƒƒƒƒƒƒƒƒƒƒŸ
}

 {store all data to logfile at the end of the program}
  for p:=1 to NoOfChoppers do
  with chopper[p] do
  if LogFileOK and online
  then Data2LogFile(p,'end of program');

  {close logfile}
  if LogFileOK then close(LogFile);

  {close actual phase files}
  if PhaseFilesOK then
  for p:=1 to NoOfChoppers do
  with chopper[p] do close(ActPhaseFile);

  {close the serial port of choppers}
  delay(delay_beforedone);
  SerClose(ComPortChopper);
  delay(delay_afterdone);

  {close the serial port of host}
  if Host.Online
  then begin
         delay(delay_beforedone);
         SerClose(ComPortHost);
         delay(delay_afterdone);
       end;

  {reset crt}
  normvideo;
  clrscr;
end.
