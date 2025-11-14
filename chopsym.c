#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <termios.h>
#include <unistd.h>
#include <getopt.h>
#include <sys/ioctl.h>
#include <sys/types.h>
#include <sys/stat.h>
#include <fcntl.h>
#include <time.h>
#include <errno.h>

#define CHOPPORT "/dev/ttySim"
#define CHOPBAUD 57600
#define CHOPBITS 8
#define CHOPPAR  0
#define CHOPFLOW 0
#define OK       0

char commbuf[512];
int  debug = 0;

int SerialOpen(const char * tty)
{
  int fd, retn;
  struct termios pts;

  /* Open serial port and set characteristics */
  if ((fd = open(tty,O_RDWR)) < 0) { 
    fprintf(stderr,"Cannot open %s\n",tty); 
    return -1;
  }

  /* Set up port characteristics */
  pts.c_cflag = B57600 | CS8 | CREAD | CLOCAL;
  pts.c_iflag = 0;
  pts.c_oflag = 0;
  pts.c_lflag = 0;
  pts.c_cc[0] = 0;
  pts.c_cc[VMIN] = 1;
  pts.c_cc[VTIME] = 0;
  if ((retn = tcsetattr(fd, TCSANOW, &pts)) < 0) {
    fprintf(stderr,"SerialOpen: Unable to set port characteristics\n");
    close(fd);
    return -1;
  }

  return fd;
}

int SerialHasChars(int fd)
{
  int retn, val;
  
  val = 0;
  if ((retn = ioctl(fd,FIONREAD,&val)) < 0) {
    return retn;
  }
  return val;
}

int SerialGetChar(int fd, char * buf, char *ch)
{
  int retn;

  if ((retn = read(fd, ch, 1)) < 0) { return retn; }
  *buf = *ch;
  //  if (debug) printf("SerialGetChar: %c\n",*ch);

  return OK;
}

int SerialPutLine(int fd, const char * buf, int len)
{
  int retn;
  //  char * term = "\r\n";
  char * term = "\r";
  if ((retn = write(fd, buf, len)) <= 0) {
    fprintf(stderr,"SerialPutLine: could not write characters\n");
    return -1;
  }
  /*
  if ((retn = write(fd, term, 1)) <= 0) {
    fprintf(stderr,"SerialPutLine: could not write terminators\n");
    return -1;
  }
  */
  return OK;
}


int HandleCommand(int fd, char buf[])
{
  char ch;
  char * refstr = "#0101DF6F#02002B59#034E2061#04692860#0501014A#06504052#0701014C#08830056#0901014E#0A314864#0B010157#0C1FB07F#0D02055E#0EFC688F#0F01025C#0GE3907B#0H01025E#0I000460#0J19706E#0K00015F$";
  char * ch1str = "#1100064B#12003F5F#134E2062#144E2063#1501014B#16692863#1700014C#18002957#19692866#1A000156#1B011159#1C01F674$";
  char * ch2str = "#2100064C#22003F60#234E2063#244E2064#2501014C#26504054#2700014D#28002958#29504057#2A000157#2B01145D#2C01FC82$";
  char * ch3str = "#3100064D#32003F61#334E2064#344E2065#3501014D#36830057#3700014E#38002959#3983025C#3A000158#3B01115B#3C02045F$";
  char * ch4str = "#4100064E#42003F62#434E2065#444E2066#4501014E#4631485D#4700014F#4800295A#49314860#4A000159#4B01105B#4C02005C$";
  char * ch5str = "#5100064F#52003F63#534E2066#54271056#55010250#561FB077#57000554#58005156#591FB07A#5A00055E#5B01105C#5C01DD84$";
  char * ch6str = "#61000650#62003F64#634E2067#644E2068#65010150#66FC6886#67000252#6800295C#69FC698A#6A00025C#6B011461#6C01E678$";
  char * ch7str = "#71000651#72003F65#734E2068#744E2069#75010151#76E39071#77000253#7800295D#79E39074#7A00025D#7B01105E#7C01E97C$";
  char * respstr = NULL;
  int lresp;
 
  printf("<- %s\n",buf);

  ch = buf[1];
  switch(ch) {
  case '1': respstr = ch1str; break;
  case '2': respstr = ch2str; break;
  case '3': respstr = ch3str; break;
  case '4': respstr = ch4str; break;
  case '5': respstr = ch5str; break;
  case '6': respstr = ch6str; break;
  case '7': respstr = ch7str; break;
  case '0': 
  default:
    respstr = refstr; 
  }
  lresp = strlen(respstr);
  printf("-> %s\n",respstr);
  SerialPutLine(fd,respstr,lresp);
  return 0;
}

void eventloop(int fd)
{
  struct timespec tm;
  char *commptr, ch;
  int retn;

  tm.tv_sec = 0;
  tm.tv_nsec = 10000; /* 10 msec sleep */
  commptr = &commbuf[0];
  memset(commbuf,0,sizeof(commbuf));
  if (debug) printf("eventloop\n");

  while(1) {
    if ((fd > 0) && SerialHasChars(fd)) {
      retn = SerialGetChar(fd,commptr,&ch);
      if (ch == '$') {
        *commptr++ = 0;
        HandleCommand(fd, commbuf);
        memset(commbuf,0,sizeof(commbuf));
        commptr = &commbuf[0];
      } else if (ch == '\n') {
        continue;
      } else {
        commptr++;
      }
    } else {
      nanosleep(&tm, NULL);
    }
  }
}


int main(int argc, char * argv[]) {
  int fd;

  if ((fd = SerialOpen(CHOPPORT)) < 0) {
    fprintf(stderr,"Can't open port %s\n",CHOPPORT);
    exit(1);
  }

  eventloop(fd);

  return 0;
}
