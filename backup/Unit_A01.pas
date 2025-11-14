unit Unit_A01;     {selbstgeschriebene Unit}


interface

uses
  dos,crt, serial, sysutils;


const
  Instrument     ='TISANE';       {name of instrument}
  ProgRelease    ='1.0';          {program release}

  NoOfChoppers   = 2;             {total number of "real" choppers}
  ReferenceNo    = 0;             {reference is "chopper" 0}

  f_quartz       = 50.4e6;        {50.4 MHz quartz clock}
  f_halfquartz   = f_quartz/2.0;  {resolution of coincidence counter}

  BaudRate2Chopper =   57600;     {baudrate of chopper data transmission}
  BaudRate2Host    =   57600;     {baudrate of host data transmission}

  InSize         =    5000;       {size of input buffer of serial interface}
  OutSize        =    5000;       {  "   " output  "    "    "        "    }

  mbspeed        =   200.0;       {if a bearing is off at this speed in rpm the chopper will be stopped}

  MinSpeed       =  2000.0;       {6000.0; modified Nov 2006} {master chopper: lowest  operational speed in rpm}
  MaxSpeed       = 18000.0;       {master chopper: fastest operational speed in rpm}

  SpeedLimit     = 18200.0;       {max. admissible speed, safety measures will be taken if violated}

  minnumerator   =       1;       {speed ratio limits}
  maxnumerator   =       9;
  mindenominator =       1;
  maxdenominator =      10;

  minphase       =    0.01;       {minimal phase in degree}
  maxphase       =  359.99;       {maximal phase in degree}

  mingate        =    0.01;       {minimal gate width in degree}
  maxgate        =    1.00;       {maximal gate width in degree}

  mincoincdelay  =     0.0;       {min delay of coincidence in æsecs}
  maxcoincdelay  = 50000.0;       {max delay of coincidence in æsecs}

  {???}
  az_limit       =     1.5;       {max. tolerable autozero voltage}

  {???}
  StatTemp_Limit =    80.0;       {max. tolerable motor stator temperature}
  ConvTemp_Limit =    50.0;       {max. tolerable drive electronics temperature}



 {commands, used to control the drive and the magnetic bearings}
  com_NoCommand  = 0;       {no command}
 {com_RunModeCCW = 1;  counter clockwise rotation not forseen for TISANE chopper}
  com_DriveOff   = 2;       {switch drive generator off}
  com_RunModeCW  = 3;       {switch drive generator to run mode; clockwise}
  com_StopOpen   = 4;       {stop and align disk in open positin}
  com_MBoff      = 5;       {switch magnetic bearing off}
  com_MBon       = 6;       {switch magnetic bearing on}
  com_StopClosed = 7;       {stop and align disk in close position}


 {constants which represent the status of the chopper}
  stat_uCok         =    $1;  {is set when uC program runs}
  stat_nomspeed     =    $2;  {is set when nominal speed is achieved}
  stat_gate         =    $4;  {is set when phase is within gate}
  stat_MBon         =    $8;  {is set when magnetic bearing is switched on}
  stat_DCon         =   $10;  {is set when DC supply voltage is on}
  stat_DriveON      =   $20;  {is set when drive is on}
  stat_DCMode       =   $40;  {is set when drive current is DC for stationary positioning}
  stat_interlock    =   $80;  {is set when interlock of electronics is open}
  stat_DiskOpen     =  $100;  {is set when rotor at standstill and open   for neutrons}
  Stat_DiskClosed   =  $200;  {is set when rotor at standstill and closed for neutrons}
  Stat_SpeedOverflow=  $400;  {is set when actual chopper speeds exceeds speedlimit}
  Stat_BearingFailed=  $800;  {is set when bearing failed at speed}
  Stat_AZVOverflow  = $1000;  {is set when AZ voltage exceeds limits}


 {data identifiers, used for data identification on data transmission PC to}
 {"real" choppers}
  id_command     = '1';   {command word}
  id_status      = '2';   {status word}
  id_refspeed    = '3';   {nominal speed}
  id_actspeed    = '4';   {actual  speed}
  id_ratio       = '5';   {ratio to nominal speed}
  id_nomphsLW    = '6';   {nominal phase / low  word}
  id_nomphsHW    = '7';   {  "       "   / high word}
  id_gate        = '8';   {gate window}
  id_actphsLW    = '9';   {actual  phase / low  word}
  id_actphsHW    = 'A';   {  "       "   / high word}
  id_actDRVcurr  = 'B';   {actual drive current}
  id_DCVolt      = 'C';   {DC supply voltage of drive generator}
  id_azvolt      = 'D';   {auto zero voltage of magnetic bearing}
  id_nomDRVcurr  = 'E';   {nominal drive current}
  id_ConvTemp    = 'F';   {temperature of LUST drive converter}
  id_StatTemp    = 'G';   {temperature of drive stator}

 {data identifiers, used for data identification on data transmission PC to}
 {virtual reference electronics}

  idref_command    = '1';     {command word}
  idref_cgate      = '2';     {gatewidth of coincidence}
  idref_refspeed   = '3';     {ref speed}
  idref_phaseLW1   = '4';     {delay of refer. mark; lo/hi word; choppernumber}
  idref_phaseHW1   = '5';
  idref_phaseLW2   = '6';
  idref_phaseHW2   = '7';
  idref_cdelayLW   = '8';     {delay of coincidence signal}
  idref_cdelayHW   = '9';


  {Time Controls}
  LogfilePeriod            = 900;  {n x sec: regular logfile entries after 900 s}
  DCModePeriod             =1200;  {n x sec: converter will be switched off after this period of DC operation}
  InputPeriod              = 120;  {n x sec: max. time in for inputs}
  StatisticsPeriod  : word = 120;  {n x sec: statistical evaluation of phases, default=120s}
  DataUpDatePeriod  : word =   6;  {(n+1)*55 ms between data updates}


  {lines on screen}
  line_ratio        =  3;
  line_nomspeed     =  4;
  line_actspeed     =  5;
  line_nomphase     =  7;
  line_actphase     =  8;
  line_mean         =  9;
  line_meandev      = 10;
  line_gate         = 12;
  line_outage       = 13;
  line_line         = 14;
  line_command      = 15;
  line_DCsupp       = 17;
  line_drivecurr    = 18;
  line_bearing      = 20;
  line_position     = 21;
  line_interface    = 22;
  line_error        = 24;




 {function key codes for calling the corresponding 'set'-routines}
  code_speed     =  59;         codename_speed  = 'F1';    {function key F1}
  code_phase     =  60;         codename_phase  = 'F2';    {function key F2}
  code_period    =  61;         codename_period = 'F3';    {function key F3}
  code_gate      =  62;         codename_gate   = 'F4';    {function key F4}
  code_outage    =  63;         codename_outage = 'F5';    {function key F5}
  code_command   =  66;         codename_command= 'F8';    {function key F8}

 {alt key codes for calling corresponding routines}
  code_AStatus      =  18;  {alt e}
  code_MicroSeconds =  20;  {alt t}
  code_unit         =  22;  {alt u}
  code_constants    =  24;  {alt o}
  code_temp         =  25;  {alt p}
  code_CStatus      =  30;  {alt a}
  code_stop         =  31;  {alt s}
  code_data         =  32;  {alt d}
  code_graphic      =  34;  {alt g}
  code_update       =  44;  {alt z}
  code_coincidence  =  46;  {alt c}
  code_ref          =  47;  {alt v}
  code_book         =  48;  {alt b}
  code_menu         =  50;  {alt m}
  code_end          =  16;  {alt q}


  {constants for formatting the data output on screen}
  len   = 12;    {max length of single chopper data entry}

  column : array[1..NoOfChoppers] of byte = (30,48);



  {new June 2006}
  HostEchoCmd    = false; {echo to the Host command}
  HostForceCS    = true;


{----------------------------------------------------------------------------}

type

  InputType=(inprogress,cancelled,ok);  {different conditions during input of data}


  OutageType=record
               Ingate   : real;      {is incremented when phase is inside gatewindow}
               Outgate  : real;      {is incremented when phase is outside gatewindow}
               Released : boolean;   {is set to start outage counters}
             end;

  AproType = record
               PutStatus: word;     {status of serial interface after put-command}
               GetStatus: word;     {status of serial interface after get-command}
               InBufferUsed : word; {free space in input  buffer}
               OutBufferUsed: word; {free space in output buffer}
             end;

  PhaseType= record           {phase values are split into two word variables}
               LW  : word;    {LowWord }
               HW  : word;    {HighWord}
             end;

  AngleType= array[1..NoOfChoppers] of real;  {used for host data transmission}

  StatisticsType = record                    {sums up data related to phase statistics}
                     StatSpeed: real;        {nominal speed at the moment of statistical evaluation}
                     StatPhase: longint;     {nominal phase at the moment of statistical evaluation}
                     StatGate : word;        {gate width at the moment of statistical evaluation}
                     Resolution: byte;       {resolution of bar graph representation}
                     Mean     : real;        {mean phase}
                     Dev      : real;        {standard deviation of mean phase}
                     Min      : longint;     {smallest measured phase}
                     Max      : longint;     {largest  measured phase}
                     Bar      : array[1..80] of word; {bar graph: bar heights}
                     NomP     : word;        {number of measured phases}
                   end;


  ChopperType = record                       {sums up chopper related parameters}
                  online        : boolean;   {true if chopper is online, false if offline}
                  coinc_active  : boolean;   {true if coincidence counter of a chopper is active}
                  Name          : string;    {chopper name}
                  DataBlock     : string;    {block of data as received from uC}
                  Status        : word;      {chopper status}
                  OldStatus     : word;      {previous chopper status}
                  AproStatus    : AproType;  {status of serial interface}
                  Command       : word;      {command word}
                  RefSpeed      : word;      {reference speed}
                  NomSpeed      : real;      {nominal speed}
                  ActSpeed      : word;      {actual chopper speed in rpm}
                  OldSpeed      : word;      {previous actual speed}
                  Ratio         : word;      {ratio to nominal speed}
                  NomPhase      : PhaseType; {nominal phase}
                  ActPhase      : PhaseType; {actual phase}
                  OutageCounter : OutageType;{counts time when phase is out of gate}
                  GateWidth     : word;      {gate window}
                  ActDriveCurr  : word;      {encoded actual drive current}
                  NomDriveCurr  : word;      {encoded nominal drive current}
                  AZVoltage     : word;      {encoded auto-zero voltage of magnetic bearings}
                  OldAZVoltage  : word;      {previous auto-zero voltage}
                  ConvTemp      : word;      {LUST drive converter temperature}
                  OldConvTemp   : word;      {previous temperature}
                  StatTemp      : word;      {drive stator temperature}
                  OldStatTemp   : word;      {previous temperature}
                  DCVoltage     : word;      {DC supply voltage of drive generator}
                  DCModeTimer   : integer; {used to switch off converter when operating in DC mode}
                  Statistics    : StatisticsType;  {summary of all statistical data}
                  ActPhaseFile  : file of longint; {files for storing actphase values}
                end;


  ReferenceType = record                     {sums up reference electronic parameters}
                  Name          : string;    {chopper name}
                  online        : boolean;
                  DataBlock     : string;    {block of data as received from uC}
                  AproStatus    : AproType;  {status of serial interface}
                  Command       : word;      {command word}
                  RefSpeed      : word;      {nominal speed}
                  GateWidth     : word;      {gate window}
                  NomPhase      : array[1..NoOfChoppers] of PhaseType;
                  LeadingChopper: 1..NoOfChoppers;
                  coincdelay    : PhaseType; {delay of coincidence signal}
                end;


  HostType    = record                       {sums up host related parameters}
                  online        : boolean;   {true if host is online, false if offline}
                  Name          : string;    {chopper name}
                  DataBlock     : string;    {block of data as received from uC}
                  AproStatus    : AproType;  {status of serial interface}
                end;

{----------------------------------------------------------------------------}

var
  Chopper           : array[1..NoOfChoppers] of ChopperType; {1..NoOfChoppers = real choppers}
  Reference         : ReferenceType;                         {reference electronics}
  Host              : HostType;                              {host computer}


  LogFile           : text;       {file that stores all chopper data}

  ComnameChopper    : string;
  ComnameHost       : string;
  ComPortChopper    : TSerialHandle;
  ComPortHost       : TSerialHandle;

  DataUpDateTimer   : integer; {used to update data output on screen}
  LogfileTimer      : integer; {used to make regular logfile entries}
  StatisticsTimer   : integer; {used to update statistical evaluation of phase values}

  {flags to control program flow}
  CheckSumOK        : boolean;    {is true as long as CheckSum is ok}
  PhaseFilesOK      : boolean;    {is true when files for phase storage are ready for read and write operations}
  LogFileOK         : boolean;    {is true when logfile is created and ready for write operations}

  p,q               : integer;    {various counters}
  ch                : char;       {a character}
  OldLogFileDate    : string;     {date of the previous Logile}

  DeviceNo          : byte;       {device number is a counter for the devices: choppers,reference,host}



  {flags to control program flow}
  DataChopper_Flag  : boolean;    {is set to display incoming data on screen}
  DataHost_Flag     : boolean;    {is set to display only host communication}
  Convert_Flag      : boolean;    {is set to convert incoming data to physical units}
  MicroSecond_Flag  : boolean;    {is set to display phases in usec}
  End_Flag          : boolean;    {is set to end the program}

  timer : array[1..10] of QWord;
   { timer : array[1..10] of time_t; }
  tickspersec : QWord;

{----------------------------------------------------------------------------}

function time2string : string;
{calculates time as a string: hh:mm:ss.xx}

function date2string : string;
{calculates date as a string: dd.mm.yy}

function LogfileDate : string;
{calculates date as a string: yy.mm.dd}

function Command2String(Command:word):string;
{converts command code to readable text}

function ratio2string(data:word):string;
{decodes ratio (given as a word variable) to numerator}
{and denominator and converts it to a string 'n/d'}

function ratio2numerator(data:longint):word;
{extracts numerator from ratio code}

function ratio2denominator(data:longint):word;
{extracts denominator frrom ratio code}

function ratio2real(data:word):real;
{ decodes ratio data (given as a word variable) to numerator  }
{ and denominator and presents the ratio as a real number: n/d}

function ratio2code(denominator,numerator:word):word;
{encodes ratio (given as denominator and numerator) as a word variable:}
{high byte = numerator, low byte = denominator                         }

function Data2DrvCurr(DataWord:word):real;
{decodes drive current data to amps}

function Data2AZVolt(DataWord:word):real;
{decodes autozero voltage data to volts}
{0 = -6V and 1023 = +6V }

function seconds2degree(seconds:real;speedrpm:real):real;
{converts a phase given in seconds to a corresponding angle in degree}

function degree2seconds(degree:real; speedrpm:real):real;
{ converts a phase given in degrees to a corresponding time in seconds }

function speed2period(speedrpm:real):real;
{ converts a given speed in rpm to a corresponding period in seconds }

function realtics2degree(phase:real;speedrpm:real):real;
{phase data (given as real number of tics) will be converted to a corresponding angle in degree}

function inttics2degree(PhaseHW,PhaseLW,Speedrpm:real):real;
{ phase data (given as high- and low-word number of tics) will be converted to a corresponding angle in degree}

function coincidencetics2degree(PhaseHW,PhaseLW,Speedrpm:real):real;
{ phase data (given as high- and low-word number of tics) of the coincidence}
{ counter will be converted to a corresponding angle in degree              }
{ note the differing resolution: f_halfquartz}

function realtics2us(phase:real):real;  {new function: 09/2003}
{a real number of phase tics is converted to us}

function inttics2us(PhaseHW,PhaseLW:word):real;  {new function: 09/2003}

function coincidencetics2us(PhaseHW,PhaseLW:word):real;  {new function: 09/2003}

function real2lowword(_real:real):word;
{extracts the low-word of a rounded real variable}

function real2highword(_real:real):word;
{extracts the high-word of a rounded real variable}

function outage2percent(ingate,outgate:real):real;
{calculates outage in percent for a given chopper}

function dec2hex(_word:word):string;
{ converts a dec-coded word variable to a 4-digit hex-number, represented }
{ by a string of 4 characters (including leading zeros, if necessary)     }

function DoCheckSum(_string : string) : string;
{ calculates the CheckSum of a given string. The CheckSum itself is }
{ a 2-digit hex-number (also represented as a string)               }

function ioresult2text(errornumber:word):string;
{converts DOS error codes to readable text}

function Celsius2Fahrenheit(degreeCelsius:real):real;
{converts a temperature given in celsius to fahrenheit}

function Data2ConvTemp(DataWord:word):real;
{decodes LUST converter data to degree celsius}
{0 = 0V = -25øC  and 1023 = 5V = +125øC       }

function Data2StatTemp(DataWord:word):real;
{decodes stator temperature data to degree celsius}

function Data2DCVolt(DataWord:word):real;
{decodes DC voltage data to volts}

function password_ok:boolean;

{----------------------------------------------------------------------------}
{----------------------------------------------------------------------------}

procedure writeline(linenumber:integer);
{writes a line to the screen}

procedure writebright(_text:string);
{writes a string in bright letters}

procedure writedark(_text:string);
{writes a string in dark letters}

procedure display_Return2Program;
{displays bottom line}

procedure MenuScreen(menutitle:string);
{displays the default menu screen}

procedure DisplayDefaultScreen;
{displays the default data output screen without printing data}

procedure us2phasedata(microseconds:real; var PhaseHW, PhaseLW: word);
{ the chopper phase given in microseconds will be converted to}
{ a corresponding number of quartz clock cycles     }

procedure us2coincidencedata(microseconds:real; var PhaseHW, PhaseLW: word);
{ the coincidence gatewidth given in microseconds will be converted to}
{ a corresponding number of quartz clock cycles     }

procedure degree2phasedata(angle:real; speedrpm:real; var PhaseHW,PhaseLW: word);
{ the chopper phase given in degrees will be converted to}
{ a corresponding number of quartz clock cycles     }

procedure degree2coincidencedata(angle:real; speedrpm:real; var PhaseHW,PhaseLW: word);
{ the chopper phase given in degrees will be converted to}
{ a corresponding number of quartz clock cycles of the coincidence counter}

procedure gotoposition(position,number:byte);
{moves cursor to predefined positions}

procedure Calculate_Mean(number:byte;var statvalues:statisticstype);
{ calculates mean and mean deviation of phases and calculates bar heights }
{ for graphical distribution of phases of chopper[number]}

{ Timer Procedures }

procedure CalibrateTimer;

procedure NewTimer(_timer: integer; ticks: integer);

procedure NewTimerSecs(_timer: integer; sec: integer);

function TimerExpired(_timer: integer) : boolean;

function RemainingTimeInSecs(_timer : integer) : integer;


{----------------------------------------------------------------------------}
{----------------------------------------------------------------------------}
{----------------------------------------------------------------------------}
{----------------------------------------------------------------------------}

implementation


function time2string: string;
{calculates time as a string: hh:mm:ss.xx}

var
  hour,min,second,sec100     : word;
  shour,smin,ssecond,ssec100 : string[2];

begin
  gettime(hour,min,second,sec100);
  str(hour   ,shour);     if hour  <10 then shour  :='0'+shour;
  str(min    ,smin);      if min   <10 then smin   :='0'+smin;
  str(second ,ssecond);   if second<10 then ssecond:='0'+ssecond;
  str(sec100 ,ssec100);   if sec100<10 then ssec100:='0'+ssec100;

  time2string:=shour+':'+smin+':'+ssecond+'.'+ssec100;
end; {funktion time2string}

{----------------------------------------------------------------------------}

function date2string:string;
{calculates date as a string: dd.mm.yy}

var
  year,month,day,dayofweek : word;
  syear,smonth,sday        : string[4];

begin
  getdate(year,month,day,dayofweek);
  str(year,syear);      delete(syear,1,2);
  str(month,smonth);    if month<10 then smonth:='0'+smonth;
  str(day,sday);        if day  <10 then sday  :='0'+sday;

  date2string:=smonth+'-'+sday+'-'+syear;
end; {funktion date2string}

{----------------------------------------------------------------------------}

function LogfileDate : string;
{calculates date as a string: yy.mm.dd}

var
  year,month,day,dayofweek : word;
  syear,smonth,sday        : string[4];

begin
  getdate(year,month,day,dayofweek);
  str(year,syear);      delete(syear,1,2);
  str(month,smonth);    if month<10 then smonth:='0'+smonth;
  str(day,sday);        if day  <10 then sday  :='0'+sday;

  LogfileDate:=syear+smonth+sday;
end; {funktion LogFileDate}

{----------------------------------------------------------------------------}

function Command2String(Command:word):string;
{converts a command code to a string variable}

begin
  case command of
       com_NoCommand : Command2String:='no command';
       com_StopOpen  : Command2String:='stop/open';
       com_StopClosed: Command2String:='stop/close';
       com_DriveOff  : Command2String:='drive off';
       com_RunModeCW : Command2String:='run up';
       com_MBon      : Command2String:='bearing on';
       com_MBoff     : Command2String:='bearng off';
       else            Command2String:='nil';
  end; {case of}
end; {command2string}

{----------------------------------------------------------------------------}

function ratio2string(data:word):string;
{decodes ratio (given as a word variable) to numerator}
{and denominator and converts it to a string 'n/d'}

var num,denom: string;
begin
  str(data and $FF,denom);        {8 lower  bits = denominator}
  str(data shr 8,num);            {8 higher bits = numerator  }
  ratio2string:=num+'/'+denom;
end;

{----------------------------------------------------------------------------}

function ratio2numerator(data:longint):word;
begin
  ratio2numerator   := data shr 8;     {8 higher bits = numerator  }
end;
{----------------------------------------------------------------------------}

function ratio2denominator(data:longint):word;
begin
  ratio2denominator := data and $FF;     {8 lower bits = numerator  }
end;
{----------------------------------------------------------------------------}

function ratio2real(data:word):real;
{ decodes ratio data (given as a word variable) to numerator  }
{ and denominator and presents the ratio as a real number: n/d}

var numerator,denominator: real;

begin
  denominator := 1.0*(data and $FF);   {8 lower  bits = denominator}
  numerator   := 1.0*(data shr 8);     {8 higher bits = numerator  }

  if denominator >0
  then ratio2real := numerator / denominator
  else ratio2real := 1.0;
end;

{----------------------------------------------------------------------------}

function ratio2code(denominator,numerator:word):word;
{encodes ratio (given as denominator and numerator) as a word variable:}
{high byte = numerator, low byte = denominator                         }
begin
  ratio2code:=denominator+(numerator shl 8);
end;

{----------------------------------------------------------------------------}

function Data2DrvCurr(DataWord:word):real;
{decodes drive current data to amps}
const curr_factor= 0.003;        {coefficient to calculate drive current}

begin Data2DrvCurr:=DataWord*curr_factor; end;

{----------------------------------------------------------------------------}

function Data2AZVolt(DataWord:word):real;
{decodes autozero voltage data to volts}
{0 = -6V and 1023 = +6V }
const
  az_factor  = 12.0/1023;  {coefficient to calculate autozero-voltage of MB}
  az_offset  = -6.0;       {offset voltage to calculate autozero-voltage of MB}
begin  Data2AZVolt:=DataWord*az_factor+az_offset end;

{----------------------------------------------------------------------------}

function seconds2degree(seconds:real;speedrpm:real):real;
{converts a phase given in seconds to a corresponding angle in degree}

begin  seconds2degree:=seconds*speedrpm*6.0;  end;

{----------------------------------------------------------------------------}

function degree2seconds(degree:real; speedrpm:real):real;
{ converts a phase given in degrees to a corresponding time in seconds }

begin
  if Speedrpm>0.0
  then degree2seconds:= degree/6.0/Speedrpm
  else degree2seconds:= 999e-6; {999usec}
end;

{----------------------------------------------------------------------------}

function speed2period(speedrpm:real):real;
{ converts a given speed in rpm to a corresponding period in seconds }

begin
  if Speedrpm>0.0
  then speed2period:= 60.0/Speedrpm
  else speed2period:= 999e-6; {999 usec}
end;

{----------------------------------------------------------------------------}

function realtics2degree(phase:real;speedrpm:real):real;
{phase data (given as real number of tics) will be converted to a corresponding angle in degree}

begin   realtics2degree:=phase/f_quartz*speedrpm*6.0;    end;

{----------------------------------------------------------------------------}

function inttics2degree(PhaseHW,PhaseLW,Speedrpm:real):real;
{ phase data (given as high- and low-word number of tics) will be converted to a corresponding angle in degree}

begin  inttics2degree:=realtics2degree(65536.0*PhaseHW+1.0*PhaseLW,speedrpm);  end;

{----------------------------------------------------------------------------}

function coincidencetics2degree(PhaseHW,PhaseLW,Speedrpm:real):real;
{ phase data (given as high- and low-word number of tics) of the coincidence}
{ counter will be converted to a corresponding angle in degree              }
{ note the differing resolution: f_halfquartz}

begin  coincidencetics2degree:=(65536.0*PhaseHW+1.0*PhaseLW)/f_halfquartz*speedrpm*6.0;  end;

{----------------------------------------------------------------------------}

function realtics2us(phase:real):real;  {new function: 09/2003}
{a real number of phase tics is converted to us}

begin  realtics2us:=phase/f_quartz*1e6;    end;

{----------------------------------------------------------------------------}

function inttics2us(PhaseHW,PhaseLW:word):real;  {new function: 09/2003}

begin  inttics2us:=(65536.0*PhaseHW+1.0*PhaseLW)/f_quartz*1e6;  end;

{----------------------------------------------------------------------------}

function coincidencetics2us(PhaseHW,PhaseLW:word):real;  {new function: 09/2003}

begin  coincidencetics2us:=(65536.0*PhaseHW+1.0*PhaseLW)/f_halfquartz*1e6;  end;

{----------------------------------------------------------------------------}

function real2lowword(_real:real):word;
{extracts the low-word of a rounded real variable}

begin  real2lowword:=(round(_real)) and $FFFF;   end;

{----------------------------------------------------------------------------}

function real2highword(_real:real):word;
{extracts the high-word of a rounded real variable}

begin  real2highword:=(round(_real)) shr 16;  end;

{----------------------------------------------------------------------------}


function outage2percent(ingate,outgate:real):real;
{calculates outage in percent for a given chopper}

begin
  if (InGate+Outgate)>0
  then outage2percent:=100.0*Outgate/(InGate+Outgate)
  else outage2percent:=0.0;
end;

{----------------------------------------------------------------------------}

function dec2hex(_word:word):string;

{ converts a dec-coded word variable to a 4-digit hex-number, represented }
{ by a string of 4 characters (including leading zeros, if necessary)     }

var
  i            : byte;
  strng,hexstr : string;

begin
  hexstr:='';
  for i:=1 to 4 do
  begin
    case _word mod 16 of
      0,1,2,3,4,5,6,7,8,9 : begin
                              str(_word mod 16,strng);
                              hexstr:=strng+hexstr;
                            end;
      10  : hexstr :='A'+hexstr;
      11  : hexstr :='B'+hexstr;
      12  : hexstr :='C'+hexstr;
      13  : hexstr :='D'+hexstr;
      14  : hexstr :='E'+hexstr;
      15  : hexstr :='F'+hexstr;
      else  hexstr :='?'+hexstr;    {indicates error in encoding}
    end; {case of}
    _word:=_word div 16;
  end;

  dec2hex:=hexstr;

end; {proc dec2hex}

{----------------------------------------------------------------------------}

function DoCheckSum(_string : string) : string;

{ calculates the CheckSum of a given string. The CheckSum itself is }
{ a 2-digit hex-number (also represented as a string)               }

var
  HexSum    : string;
  sum,k,m   : word;

begin
  sum:=0;

  for k:=1 to length(_string) do
  for m:=35 to 74 do              {checks ASCII characters '#'...'0'...'F',...,'J'}
  if _string[k]=chr(m)
  then sum:=sum+ord(chr(m));      {CheckSum as dec-number}

  HexSum:=dec2hex(sum);           {CheckSum as 4-digit hex-number (string format)}

  DoCheckSum:=copy(hexsum,3,2);   {last two digits of originally 4-digit hexsum}

end; {func DoCheckSum}

{----------------------------------------------------------------------------}

function ioresult2text(errornumber:word):string;
begin
  case errornumber of
       2 : ioresult2text:='file not found';
       3 : ioresult2text:='path not found';
       4 : ioresult2text:='too many open files';
       5 : ioresult2text:='file access denied';
       6 : ioresult2text:='invalid file handle';
      12 : ioresult2text:='invalid file access mode';
      15 : ioresult2text:='invalid drive number';
      16 : ioresult2text:='cannot remove current directory';
      17 : ioresult2text:='cannot rename across drives';
     100 : ioresult2text:='disk read error';
     102 : ioresult2text:='file not assigned';
     103 : ioresult2text:='file not open';
     104 : ioresult2text:='file not open for input';
     105 : ioresult2text:='file not open for output';
     106 : ioresult2text:='invalid numeric format';
     150 : ioresult2text:='disk is write protected';
      else ioresult2text:='error not in list';
  end;
end;  {proc ioresult2text}

{----------------------------------------------------------------------------}

function Celsius2Fahrenheit(degreeCelsius:real):real;
begin
  Celsius2Fahrenheit:=1.8*degreeCelsius+32.0;
end;

{----------------------------------------------------------------------------}

function Data2ConvTemp(DataWord:word):real;
{decodes LUST converter data to degree celsius}
{0 = 0V = -25øC  and 1023 = 5V = +125øC       }

const
  temp_factor= 150.0/1023;       {coefficient to calculate temperature}
  temp_offset= -25.0;

begin Data2ConvTemp:=DataWord*temp_factor+temp_offset; end;

{----------------------------------------------------------------------------}

function Data2StatTemp(DataWord:word):real;
{decodes stator temperature data to degree celsius}
const
  {100øC = 1000 Ohm = DW=860}
  { 22øC =  580 Ohm = DW=256}

  factor=0.6954;
  offset=401.956;

var R : real;  {resistance, temperature}

begin
  R:=factor*DataWord+offset;

  Data2StatTemp:= -123.9+0.284*R-5.918E-5*R*R;  {KTY84 sensor characteristics}
end;

{----------------------------------------------------------------------------}

function Data2DCVolt(DataWord:word):real;
{decodes DC voltage data to volts}
const DCVolt_factor= 0.4365;  {coefficient to calculate DC supply voltage of drive generator}

begin Data2DCVolt:=DataWord*DCVolt_factor; end;

{----------------------------------------------------------------------------}

function password_ok : boolean;

var password : string;
    _input   : inputtype;
    _Timer   : integer;
    i        : integer;

begin
  MenuScreen('Password');

  {Input of Password}
  textattr:=yellow+16*blue;
  gotoxy(12, 6);  write('please enter your password : ');

  password    := '';
  _input      := inprogress;
  _Timer      := 5;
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
                         or (password='NM')
                         or (password='SP')
                         or (password='CG')
                         then _input:=ok
                         else _input:=cancelled;
      end; {case of}
    end;   {if keypressed}

  until (_input=ok) or (_input=cancelled) or TimerExpired(_Timer);

  if _input=ok
  then password_ok:=true
  else begin
         password_ok:=false;
         textattr:=white+16*red;
         gotoxy(12, 8); write('    access denied! wrong password!    ');
         gotoxy(12,10); write(' - hit any key to return to program - ');
         repeat until keypressed or Timerexpired(_Timer);

         if keypressed then ch:=readkey;
       end;


end;

{----------------------------------------------------------------------------}


{----------------------------------------------------------------------------}

procedure writeline(linenumber:integer);
{writes a line to the screen}
var i : integer;

begin
  gotoxy(1,linenumber);  for i:=1 to 80 do write('Ä');
end;

{----------------------------------------------------------------------------}

procedure writebright(_text:string);
{writes a string in bright letters}
var oldTextAttr : byte;
begin
  oldTextAttr:=TextAttr;
  TextAttr:=black+16*lightcyan;
  write(_text);
  TextAttr:=oldTextAttr;
end;

{----------------------------------------------------------------------------}

procedure writedark(_text:string);
{writes a string in dark letters}
var oldTextAttr : byte;
begin
  oldTextAttr:=TextAttr;
  TextAttr:=black+16*cyan;
  write(_text);
  TextAttr:=oldTextAttr;
end;

{----------------------------------------------------------------------------}
procedure display_Return2Program;
{displays bottom line}
var
  oldtextattr:byte;
begin
  oldtextattr:=textattr;
  textattr:=black+16*lightgray;
  gotoxy( 1,25); clreol;
  gotoxy(22,25); write(chr(16),' hit any key to return to program');
  textattr:=oldtextattr;
end;
{----------------------------------------------------------------------------}

procedure MenuScreen(menutitle:string);
{displays the default menu screen}

begin
  TextAttr:=Yellow+16*Blue;
  clrscr;

  TextAttr:=Black+16*LightGray;
  gotoxy(1,1); clreol;

  gotoxy(40-length(menutitle) div 2, 1);     {centers the title}
  write(menutitle);
  clreol;

end; {MenuScreen}

{----------------------------------------------------------------------------}

procedure DisplayDefaultScreen;
{displays the default data output screen without printing data}

const
   col_a = 1;
   col_b = 4;

var i : byte;

begin
  TextAttr:=LightGray+16*Blue;
  clrscr;
  writeline(line_line);

  if Convert_Flag then       {data will be converted to physical units}
  begin
    gotoxy(col_b,line_ratio);             write('ratio                :');
    gotoxy(col_b,line_nomspeed);          write('nom speed      [rpm] :');
    gotoxy(col_b,line_actspeed);          write('act speed      [rpm] :');
    gotoxy(col_b,line_position);          write('disk slot position   :');

    if MicroSecond_Flag   {display phases in microseconds}
    then begin
           gotoxy(col_b,line_nomphase);   write('nom phase       [us] :');
           gotoxy(col_b,line_actphase);   write('act phase       [us] :');
           gotoxy(col_b,line_mean);       write('mean phase      [us] :');
           gotoxy(col_b,line_meandev);    write('mean dev        [us] :');
           gotoxy(col_b,line_gate);       write('gate width      [us] :');
         end
    else begin          {display phases in degrees}
           gotoxy(col_b,line_nomphase);   write('nom phase        [ø] :');
           gotoxy(col_b,line_actphase);   write('act phase        [ø] :');
           gotoxy(col_b,line_mean);       write('mean phase       [ø] :');
           gotoxy(col_b,line_meandev);    write('mean dev         [ø] :');
           gotoxy(col_b,line_gate);       write('gate width       [ø] :');
         end;



    gotoxy(col_b,line_outage);            write('outage           [%] :');
    gotoxy(col_b,line_bearing);           write('magnetic bearing [V] :');
    gotoxy(col_b,line_drivecurr);         write('drive current    [A] :');
    gotoxy(col_b,line_DCsupp);            write('DC supply        [V] :');
    gotoxy(col_b,line_command);           write('last command         :');
    gotoxy(col_b,line_interface);         write('interface            :');
  end
  else         {display data as received from chopper controllers}
  begin
    gotoxy(col_b,line_ratio);             write('ratio                :');
    gotoxy(col_b,line_nomspeed);          write('nom speed            :');
    gotoxy(col_b,line_actspeed);          write('act speed            :');
    gotoxy(col_b,line_nomphase);          write('nom  phase           :');
    gotoxy(col_b,line_actphase);          write('act  phase           :');
    gotoxy(col_b,line_gate);              write('gate width           :');
    gotoxy(col_b,line_bearing);           write('AZ voltage of MB     :');
    gotoxy(col_b,line_drivecurr);         write('drive current        :');
    gotoxy(col_b,line_DCsupp);            write('DC supply            :');
    gotoxy(col_b,line_command);           write('last command         :');
    gotoxy(col_b,line_interface);         write('chopper status       :');
  end;


  {top line}
  TextAttr:=Black+16*LightGray;
  gotoxy( 1, 1);  clreol;
  gotoxy( 1, 1);  write(instrument+' Chopper Operating Program');

  {second line: chopper names}
  gotoxy( 1, 2);  clreol;
  gotoxy( 1, 2);  write('Forschungszentrum Juelich');
  for i:=1 to NoOfChoppers do
  begin gotoxy(column[i],2); write(Chopper[i].Name:len); end;

  {bottom line}
  gotoxy( 1,25);  clreol;
  gotoxy(39,25);  write('stop  ³  menu  ³  program end');

  TextAttr:=Red+16*Lightgray;
  gotoxy(39,25);  write('s');
  gotoxy(48,25);  write('m');
  gotoxy(70,25);  write('ctrl end');

  {display function keys}
  TextAttr:=Blue+16*Cyan;
  gotoxy(col_a,line_nomspeed);   write(codename_speed);
  gotoxy(col_a,line_nomphase);   write(codename_phase);
  gotoxy(col_a,line_gate);       write(codename_gate);
  gotoxy(col_a,line_command);    write(codename_command);
  gotoxy(col_a,line_outage);     write(codename_outage);
  gotoxy(col_a,line_mean);       write(codename_period);

end; {procedure DisplayDefaultScreen}

{----------------------------------------------------------------------------}

procedure us2phasedata(microseconds:real; var PhaseHW, PhaseLW: word);
{ the chopper phase given in microseconds will be converted to}
{ a corresponding number of quartz clock cycles     }

begin
  PhaseHW := real2highword(microseconds/1e6*f_quartz);   {high word}
  PhaseLW := real2lowword (microseconds/1e6*f_quartz);   {low  word}
end;

{----------------------------------------------------------------------------}

procedure us2coincidencedata(microseconds:real; var PhaseHW, PhaseLW: word);
{ the coincidence gatewidth given in microseconds will be converted to}
{ a corresponding number of quartz clock cycles     }

begin
  PhaseHW := real2highword(microseconds/1e6*f_halfquartz);   {high word}
  PhaseLW := real2lowword (microseconds/1e6*f_halfquartz);   {low  word}
end;

{----------------------------------------------------------------------------}

procedure degree2phasedata(angle:real; speedrpm:real; var PhaseHW,PhaseLW: word);
{ the chopper phase given in degrees will be converted to}
{ a corresponding number of quartz clock cycles     }

begin
  PhaseHW := real2highword(degree2seconds(angle,speedrpm)*f_quartz);   {high word}
  PhaseLW := real2lowword (degree2seconds(angle,speedrpm)*f_quartz);   {low  word}
end;

{----------------------------------------------------------------------------}

procedure degree2coincidencedata(angle:real; speedrpm:real; var PhaseHW,PhaseLW: word);
{ the chopper phase given in degrees will be converted to}
{ a corresponding number of quartz clock cycles of the coincidence counter}


begin
  PhaseHW := real2highword(degree2seconds(angle,speedrpm)*f_halfquartz);   {high word}
  PhaseLW := real2lowword (degree2seconds(angle,speedrpm)*f_halfquartz);   {low  word}
end;

{----------------------------------------------------------------------------}

procedure gotoposition(position,number:byte);
{moves cursor to predefined positions}
begin
  case number of
       0 : gotoxy(18,18);
       1 : gotoxy(18, 5);
       2 : gotoxy(18, 6);
       3 : gotoxy(18, 9);
       4 : gotoxy(18,12);
       5 : gotoxy(18,13);
      else gotoxy(18,19);
  end;

  if position=2 then gotoxy(wherex+23,wherey);

end;

{----------------------------------------------------------------------------}

procedure Calculate_Mean(number:byte;var statvalues:statisticstype);
{ calculates mean and mean deviation of phases and calculates bar heights }
{ for graphical distribution of phases of chopper[number]}

const
  maxarray = 3700;   {max array size}
  accuracy = 0.0025; {is the resolution of bar graph representation expressed in degrees}
  minresolution = 3; {new since Dec 2006}

var
  k,n     : integer;
  NomP    : word;                          {Number Of Measured Phases}
  phase   : array[1..maxarray] of longint; {array of measured actual phases}
  maxbar  : word;                          {max bar height}

begin

  with statvalues do
  begin
    {store present nominal speed as statistics.statspeed}
    statspeed:=chopper[number].nomspeed;

    {save present nominal phase value as statistics.statphase}
    statphase:= 65536*Chopper[number].NomPhase.HW + Chopper[number].NomPhase.LW;

    {save present gate width value as statistics.setphase}
    statgate:= Chopper[number].Gatewidth;


    {calculate the resolution (in tics) of bar graph representation}
    if statspeed>=minspeed    {omit division by zero}
    then resolution:=round(f_quartz*accuracy/6.0/statspeed)
    else resolution:=3;  {tics}

    {resolution must be odd!}
    if not(odd(resolution)) then resolution:=resolution+1;

    {minimal resolution shall be 3 tics}
    if resolution < minresolution then resolution:=minresolution;

    {read phase values from file}
    for k:=1 to maxarray do phase[k]:=0;             {reset array}
    NomP :=0;                                        {reset counter}

    seek(chopper[number].ActPhaseFile,0);            {search for first file entry}

    while not eof(chopper[number].ActPhaseFile) do   {not end of file}
    begin
      NomP:=NomP+1;                                  {count number of phase entries}
      read(chopper[number].ActPhaseFile,phase[NomP]);{read the phase record and save entry to array x}
    end;

    rewrite(chopper[number].ActPhaseFile);           {delete file entries}


    {calculation of mean, min and max phase}
    min  := phase[1];  max := phase[1];    mean := 0;


    for k:=1 to NomP do
    begin
      mean:= mean+phase[k];                        {sum up phase values}
      if phase[k] > max then max:=phase[k];        {max phase}
      if phase[k] < min then min:=phase[k];        {min phase}
    end;

    if NomP>0 then mean:=mean/NomP else mean:=0.0; {mean phase}


    {calculation of mean deviation}
    dev:=0.0;

    for k:=1 to NomP do dev := dev + sqr(mean-1.0*phase[k]);

    if  NomP>1 then dev:=sqrt(dev/(NomP-1)) else dev:=0.0;  {mean deviation}


    {calculation of bar heights for later graphical representation}
    for k:=1 to 80 do bar[k]:=0;                        {reset bar array}
    maxbar  := 0;                                       {reset max bar height}


    for n:=5 to 75 do        {71 bars, i.e. use column 5 to 75 of screen}
    begin
      for k:=1 to NomP do
      {assign phase values to bars}
      if  (phase[k] >= statphase+(n-40)*Resolution-(Resolution div 2))
      and (phase[k] <= statphase+(n-40)*Resolution+(Resolution div 2))
      then bar[n]:=bar[n]+1;

      if  bar[n] > maxbar then maxbar:=bar[n];         {max bar height}
    end;
    if maxbar > 20 then                                {limit bar heights to 20}
    for k:=1 to 80 do bar[k]:=round(bar[k]*20.0/maxbar);

  end;


end; {Calculate_Mean}

{----------------------------------------------------------------------------}
{----------------------------------------------------------------------------}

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

function RemainingTimeInSecs(_timer : integer) : integer;
var
    t, dt: QWord;
begin
    t := GetTickCount64;
    dt := timer[_timer] - t;
    RemainingTimeInSeconds := longword(dt div tickspersec);
end;

end.{unit convert}
