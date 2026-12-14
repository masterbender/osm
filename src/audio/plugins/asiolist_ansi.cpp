// The ASIO SDK's driver list passes char strings to the generic Win32 calls (RegOpenKey,
// RegQueryValueEx, CharLowerBuff), which only works in an ANSI build. qmake defines
// UNICODE for the whole project, so compile the SDK file through here without it.
#undef UNICODE
#undef _UNICODE
#include "host/pc/asiolist.cpp"
