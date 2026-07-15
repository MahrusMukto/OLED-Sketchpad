import processing.serial.*;

int oledWidth = 128;
int oledHeight = 64;
int yellowRows = 16;
int displayScale = 7;
int toolbarHeight = 90;
int canvasX = 0;
int canvasY = 90;
int baudRate = 115200;

int pencil = 0;
int eraser = 1;
int selectedTool = pencil;
int eraserRadius = 2;

int buttonY = 20;
int buttonWidth = 145;
int buttonHeight = 48;
int pencilButtonX = 20;
int eraserButtonX = 180;
int clearButtonX = 340;

int previousOledX = -1;
int previousOledY = -1;

boolean[] oledPixels;
boolean currentlyDrawing = false;
boolean serialConnected = false;

String portName = "COM4";
String serialStatus = "Not connected";

Serial esp32Port;

void setup(){
  size(896,538);
  oledPixels = new boolean[oledWidth * oledHeight];
  pixelDensity(1);
  noSmooth();
  frameRate(120);
  surface.setTitle("OLED Sketchpad");
  surface.setResizable(false);
  connectToEsp32();
}

void draw(){
  background(24);
  drawToolbar();
  drawOledPreview();
  drawCursorPreview();
}

void connectToEsp32(){
  String[] ports = Serial.list();
  boolean portFound = false;

  for(int i = 0;i < ports.length;i++){
    if(ports[i].equals(portName)){
      portFound = true;
    }
  }

  if(!portFound){
    serialStatus = portName + " not found";
    return;
  }

  try{
    esp32Port = new Serial(this,portName,baudRate);
    delay(1800);
    esp32Port.clear();
    serialConnected = true;
    serialStatus = portName;
    sendCommand("C");
  }
  catch(Exception error){
    serialConnected = false;
    serialStatus = "Connection failed";
    println(error.getMessage());
  }
}

void sendCommand(String command){
  if(!serialConnected){
    return;
  }

  if(esp32Port == null){
    return;
  }

  try{
    esp32Port.write(command + "\n");
  }
  catch(Exception error){
    serialConnected = false;
    serialStatus = "Disconnected";
    println(error.getMessage());
  }
}

void drawToolbar(){
  noStroke();
  fill(24);
  rect(0,0,width,toolbarHeight);

  drawToolButton(pencilButtonX,buttonY,"PENCIL [P]",selectedTool == pencil);
  drawToolButton(eraserButtonX,buttonY,"ERASER [E]",selectedTool == eraser);
  drawToolButton(clearButtonX,buttonY,"CLEAR [C]",false);

  int statusX = 560;

  if(serialConnected){
    fill(70,220,120);
  }else{
    fill(240,80,80);
  }

  circle(statusX,44,12);

  fill(230);
  textAlign(LEFT,CENTER);
  textSize(13);
  text(serialStatus,statusX + 12,44);
}

void drawToolButton(int buttonX,int buttonTop,String label,boolean selected){
  strokeWeight(2);

  if(selected){
    fill(238);
    stroke(255);
  }else{
    fill(55);
    stroke(95);
  }

  rect(buttonX,buttonTop,buttonWidth,buttonHeight,9);

  if(selected){
    fill(20);
  }else{
    fill(235);
  }

  noStroke();
  textAlign(CENTER,CENTER);
  textSize(16);
  text(label,buttonX + buttonWidth / 2,buttonTop + buttonHeight / 2);
}

void drawOledPreview(){
  noStroke();
  fill(0);
  rect(canvasX,canvasY,oledWidth * displayScale,oledHeight * displayScale);

  for(int y = 0;y < oledHeight;y++){
    for(int x = 0;x < oledWidth;x++){
      if(getPixel(x,y)){
        if(y < yellowRows){
          fill(255,210,25);
        }else{
          fill(30,150,255);
        }

        rect(canvasX + x * displayScale,canvasY + y * displayScale,displayScale,displayScale);
      }
    }
  }

  stroke(255,255,255,75);
  strokeWeight(1);
  line(canvasX,canvasY + yellowRows * displayScale,canvasX + oledWidth * displayScale,canvasY + yellowRows * displayScale);

  noFill();
  stroke(130);
  strokeWeight(2);
  rect(canvasX,canvasY,oledWidth * displayScale - 1,oledHeight * displayScale - 1);
}

void drawCursorPreview(){
  if(!insideCanvas(mouseX,mouseY)){
    return;
  }

  int oledX = screenToOledX(mouseX);
  int oledY = screenToOledY(mouseY);

  if(selectedTool == pencil){
    noFill();
    stroke(255);
    strokeWeight(1);
    rect(canvasX + oledX * displayScale,canvasY + oledY * displayScale,displayScale,displayScale);
  }else{
    float centerX = canvasX + oledX * displayScale + displayScale / 2.0;
    float centerY = canvasY + oledY * displayScale + displayScale / 2.0;
    float diameter = (eraserRadius * 2 + 1) * displayScale;

    noFill();
    stroke(255,100,100);
    strokeWeight(1);
    circle(centerX,centerY,diameter);
  }
}

void mousePressed(){
  if(buttonHit(pencilButtonX,buttonY)){
    selectedTool = pencil;
    return;
  }

  if(buttonHit(eraserButtonX,buttonY)){
    selectedTool = eraser;
    return;
  }

  if(buttonHit(clearButtonX,buttonY)){
    clearCanvas();
    return;
  }

  if(!insideCanvas(mouseX,mouseY)){
    return;
  }

  currentlyDrawing = true;
  previousOledX = screenToOledX(mouseX);
  previousOledY = screenToOledY(mouseY);
  applyStroke(previousOledX,previousOledY,previousOledX,previousOledY);
}

void mouseDragged(){
  if(!currentlyDrawing){
    return;
  }

  if(!insideCanvas(mouseX,mouseY)){
    previousOledX = -1;
    previousOledY = -1;
    return;
  }

  int currentOledX = screenToOledX(mouseX);
  int currentOledY = screenToOledY(mouseY);

  if(previousOledX < 0 || previousOledY < 0){
    previousOledX = currentOledX;
    previousOledY = currentOledY;
    applyStroke(currentOledX,currentOledY,currentOledX,currentOledY);
    return;
  }

  if(currentOledX == previousOledX && currentOledY == previousOledY){
    return;
  }

  applyStroke(previousOledX,previousOledY,currentOledX,currentOledY);

  previousOledX = currentOledX;
  previousOledY = currentOledY;
}

void mouseReleased(){
  currentlyDrawing = false;
  previousOledX = -1;
  previousOledY = -1;
}

void keyPressed(){
  if(key == 'p' || key == 'P'){
    selectedTool = pencil;
  }

  if(key == 'e' || key == 'E'){
    selectedTool = eraser;
  }

  if(key == 'c' || key == 'C'){
    clearCanvas();
  }
}

void applyStroke(int x1,int y1,int x2,int y2){
  boolean erasing = false;

  if(selectedTool == eraser){
    erasing = true;
  }

  drawStroke(x1,y1,x2,y2,erasing);

  String commandType = "P";

  if(erasing){
    commandType = "E";
  }

  sendCommand(commandType + "," + x1 + "," + y1 + "," + x2 + "," + y2);
}

void drawStroke(int x1,int y1,int x2,int y2,boolean erasing){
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

void applyTool(int centerX,int centerY,boolean erasing){
  if(!erasing){
    setPixel(centerX,centerY,true);
    return;
  }

  for(int yOffset = -eraserRadius;yOffset <= eraserRadius;yOffset++){
    for(int xOffset = -eraserRadius;xOffset <= eraserRadius;xOffset++){
      int distance = xOffset * xOffset + yOffset * yOffset;

      if(distance <= eraserRadius * eraserRadius){
        setPixel(centerX + xOffset,centerY + yOffset,false);
      }
    }
  }
}

void clearCanvas(){
  for(int i = 0;i < oledPixels.length;i++){
    oledPixels[i] = false;
  }

  sendCommand("C");
}

void setPixel(int x,int y,boolean state){
  if(x < 0 || x >= oledWidth || y < 0 || y >= oledHeight){
    return;
  }

  oledPixels[y * oledWidth + x] = state;
}

boolean getPixel(int x,int y){
  if(x < 0 || x >= oledWidth || y < 0 || y >= oledHeight){
    return false;
  }

  return oledPixels[y * oledWidth + x];
}

boolean insideCanvas(int screenX,int screenY){
  if(screenX < canvasX){
    return false;
  }

  if(screenX >= canvasX + oledWidth * displayScale){
    return false;
  }

  if(screenY < canvasY){
    return false;
  }

  if(screenY >= canvasY + oledHeight * displayScale){
    return false;
  }

  return true;
}

int screenToOledX(int screenX){
  int oledX = (screenX - canvasX) / displayScale;
  return constrain(oledX,0,oledWidth - 1);
}

int screenToOledY(int screenY){
  int oledY = (screenY - canvasY) / displayScale;
  return constrain(oledY,0,oledHeight - 1);
}

boolean buttonHit(int buttonX,int buttonTop){
  if(mouseX < buttonX || mouseX > buttonX + buttonWidth){
    return false;
  }

  if(mouseY < buttonTop || mouseY > buttonTop + buttonHeight){
    return false;
  }

  return true;
}
