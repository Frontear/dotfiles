#include <stdio.h>

#include "app/greet.h"

int main(int argc, char *argv[]) {
  printf("Hello %s!\n", get_greeting());

  return 0;
}