#include <Wire.h>
#include <Adafruit_GFX.h>
#include <Adafruit_SSD1306.h>

const int screenWidth = 128;
const int screenHeight = 64;
const int sdaPin = 23;
const int sclPin = 22;
const int buzzerPin = 4;
const int oledAddress = 0x3C;
const int eraserRadius = 2;
const int displayInterval = 25;
const int noteInterval = 65;
const int noteDuration = 50;

Adafruit_SSD1306 display(screenWidth,screenHeight,&Wire,-1);

const int pencilNotes[] = {523,659,784,659,880,784};
const int eraserNotes[] = {392,349,330,294,262,294};

const int pencilNoteCount = 6;
const int eraserNoteCount = 6;

char commandBuffer[64];

int commandLength = 0;
int pencilNoteIndex = 0;
int eraserNoteIndex = 0;

bool displayChanged = false;

unsigned long lastDisplayTime = 0;
unsigned long lastNoteTime = 0;

void setup(){
  Serial.begin(115200);
  Wire.begin(sdaPin,sclPin);
  Wire.setClock(400000);
  pinMode(buzzerPin,OUTPUT);

  if(!display.begin(SSD1306_SWITCHCAPVCC,oledAddress,true,false)){
    while(true){
      delay(100);
    }
  }

  display.clearDisplay();
  display.display();
  Serial.println("READY");
}

void loop(){
  readSerial();
  refreshDisplay();
}

void readSerial(){
  while(Serial.available() > 0){
    char nextChar = (char)Serial.read();

    if(nextChar == '\n'){
      commandBuffer[commandLength] = '\0';

      if(commandLength > 0){
        processCommand(commandBuffer);
      }

      commandLength = 0;
    }else if(nextChar != '\r'){
      if(commandLength < 63){
        commandBuffer[commandLength] = nextChar;
        commandLength++;
      }else{
        commandLength = 0;
      }
    }
  }
}

void processCommand(char command[]){
  if(command[0] == 'C'){
    clearScreen();
    return;
  }

  if(command[0] != 'P' && command[0] != 'E'){
    return;
  }

  if(command[1] != ','){
    return;
  }

  int x1,y1,x2,y2;
  int valuesRead = sscanf(command + 2,"%d,%d,%d,%d",&x1,&y1,&x2,&y2);

  if(valuesRead != 4){
    return;
  }

  x1 = constrain(x1,0,screenWidth - 1);
  y1 = constrain(y1,0,screenHeight - 1);
  x2 = constrain(x2,0,screenWidth - 1);
  y2 = constrain(y2,0,screenHeight - 1);

  bool erasing = false;

  if(command[0] == 'E'){
    erasing = true;
  }

  drawStroke(x1,y1,x2,y2,erasing);
  displayChanged = true;
  playToolNote(erasing);
}

void drawStroke(int x1,int y1,int x2,int y2,bool erasing){
  int differenceX = abs(x2 - x1);
  int stepX = -1;

  if(x1 < x2){
    stepX = 1;
  }

  int differenceY = -abs(y2 - y1);
  int stepY = -1;

  if(y1 < y2){
    stepY = 1;
  }

  int error = differenceX + differenceY;

  while(true){
    applyTool(x1,y1,erasing);

    if(x1 == x2 && y1 == y2){
      break;
    }

    int doubleError = error * 2;

    if(doubleError >= differenceY){
      error = error + differenceY;
      x1 = x1 + stepX;
    }

    if(doubleError <= differenceX){
      error = error + differenceX;
      y1 = y1 + stepY;
    }
  }
}

void applyTool(int x,int y,bool erasing){
  if(!erasing){
    display.drawPixel(x,y,SSD1306_WHITE);
    return;
  }

  for(int yOffset = -eraserRadius;yOffset <= eraserRadius;yOffset++){
    for(int xOffset = -eraserRadius;xOffset <= eraserRadius;xOffset++){
      int distance = xOffset * xOffset + yOffset * yOffset;

      if(distance <= eraserRadius * eraserRadius){
        int pixelX = x + xOffset;
        int pixelY = y + yOffset;

        if(pixelX >= 0 && pixelX < screenWidth && pixelY >= 0 && pixelY < screenHeight){
          display.drawPixel(pixelX,pixelY,SSD1306_BLACK);
        }
      }
    }
  }
}

void playToolNote(bool erasing){
  unsigned long currentTime = millis();

  if(currentTime - lastNoteTime < noteInterval){
    return;
  }

  int frequency = 0;

  if(erasing){
    frequency = eraserNotes[eraserNoteIndex];
    eraserNoteIndex++;

    if(eraserNoteIndex >= eraserNoteCount){
      eraserNoteIndex = 0;
    }
  }else{
    frequency = pencilNotes[pencilNoteIndex];
    pencilNoteIndex++;

    if(pencilNoteIndex >= pencilNoteCount){
      pencilNoteIndex = 0;
    }
  }

  tone(buzzerPin,frequency,noteDuration);
  lastNoteTime = currentTime;
}

void clearScreen(){
  display.clearDisplay();
  displayChanged = true;
  pencilNoteIndex = 0;
  eraserNoteIndex = 0;
  tone(buzzerPin,1047,80);
}

void refreshDisplay(){
  unsigned long currentTime = millis();

  if(displayChanged && currentTime - lastDisplayTime >= displayInterval){
    display.display();
    displayChanged = false;
    lastDisplayTime = currentTime;
  }
}