.MODEL SMALL
.STACK 100H

.DATA
    FILENAME DB "Records.TXT",0
    TEMPFILE DB "TEMP.TXT",0
    HANDLE   DW ?
    FOUND    DB 0

    HEADER DB "Sr#  Name        Family  Water   Flour   Pulses",13,10
       DB "====================================================",13,10
HEADER_END LABEL BYTE
HEAD_LEN EQU HEADER_END - HEADER


    BUFFER DB 52 DUP(' ')
    TEMP_SR DB ?

    IN_BUF DB 15,?,15 DUP(' ')

    MENU_MSG DB 0DH,0AH,"1.Add  2.Update  3.Delete  4.Exit : $"
    P_SR   DB 0DH,0AH,"Enter Sr# (1-9): $"
    P_NAME DB 0DH,0AH,"Enter Name: $"
    P_FAM  DB 0DH,0AH,"Enter Family Members: $"
    P_WAT  DB 0DH,0AH,"Enter Water: $"
    P_FLO  DB 0DH,0AH,"Enter Flour: $"
    P_PUL  DB 0DH,0AH,"Enter Pulses: $"

    SUCCESS_MSG DB 0DH,0AH,">> Operation Successful!$"
    ERR_DUP DB 0DH,0AH,">> Error: Duplicate Sr#!$"
    ERR_NOTFOUND DB 0DH,0AH,">> Error: Record Not Found!$"

.CODE
MAIN PROC
    MOV AX,@DATA
    MOV DS,AX
    MOV ES,AX

MENU:
    LEA DX,MENU_MSG
    MOV AH,09H
    INT 21H

    MOV AH,01H
    INT 21H

    CMP AL,'1'
    JE DO_ADD
    CMP AL,'2'
    JE DO_UPDATE
    CMP AL,'3'
    JE DO_DELETE
    CMP AL,'4'
    JE EXIT
    JMP MENU

; ================= ADD =================
DO_ADD:
    LEA DX,P_SR
    MOV AH,09H
    INT 21H
    MOV AH,01H
    INT 21H
    MOV TEMP_SR,AL

    CALL CHECK_DUPLICATE
    JC DUP_ERR

    CALL PREPARE_BUFFER
    CALL INPUT_FIELDS
    CALL FILE_APPEND

    LEA DX,SUCCESS_MSG
    MOV AH,09H
    INT 21H
    JMP MENU

DUP_ERR:
    LEA DX,ERR_DUP
    MOV AH,09H
    INT 21H
    JMP MENU

; ================= UPDATE =================
DO_UPDATE:
    MOV BL,1
    JMP UPDATE_DELETE

; ================= DELETE =================
DO_DELETE:
    MOV BL,0

UPDATE_DELETE:
    LEA DX,P_SR
    MOV AH,09H
    INT 21H
    MOV AH,01H
    INT 21H
    MOV TEMP_SR,AL
    MOV FOUND,0

    ; open original
    MOV AH,3DH
    MOV AL,0
   ; LEA DX,FILENAME
    INT 21H
    JC MENU
    MOV HANDLE,AX

    ; create temp
    MOV AH,3CH
    MOV CX,0
    LEA DX,TEMPFILE
    INT 21H
    MOV BX,AX

    ; write header
    MOV AH,40H
    MOV CX,HEAD_LEN
    LEA DX,HEADER
    INT 21H

    ; skip header
    MOV AH,42H
    MOV AL,0
    MOV BX,HANDLE
    XOR CX,CX
    MOV DX,HEAD_LEN
    INT 21H

READ_LOOP:
    MOV AH,3FH
    MOV BX,HANDLE
    MOV CX,52
    LEA DX,BUFFER
    INT 21H
    CMP AX,0
    JE FINISH

    MOV AL,BUFFER[0]
    CMP AL,TEMP_SR
    JE MATCH

    MOV AH,40H
    MOV CX,52
    LEA DX,BUFFER
    INT 21H
    JMP READ_LOOP

MATCH:
    MOV FOUND,1
    CMP BL,0
    JE READ_LOOP      ; DELETE skips

    ; UPDATE
    CALL PREPARE_BUFFER
    CALL INPUT_FIELDS

    MOV AH,40H
    MOV CX,52
    LEA DX,BUFFER
    INT 21H
    JMP READ_LOOP

FINISH:
    MOV AH,3EH
    MOV BX,HANDLE
    INT 21H
    MOV AH,3EH
    INT 21H

    MOV AH,41H
  ;  LEA DX,FILENAME
    INT 21H

    MOV AH,56H
    LEA DX,TEMPFILE
   ; LEA DI,FILENAME
    INT 21H

    CMP FOUND,1
    JE OK

    LEA DX,ERR_NOTFOUND
    MOV AH,09H
    INT 21H
    JMP MENU

OK:
    LEA DX,SUCCESS_MSG
    MOV AH,09H
    INT 21H
    JMP MENU

EXIT:
    MOV AH,4CH
    INT 21H
MAIN ENDP

; ================= PROCEDURES =================

INPUT_FIELDS PROC
    LEA DX,P_NAME
    CALL GET_INPUT
    MOV SI,OFFSET IN_BUF+2
    MOV DI,OFFSET BUFFER+5
    MOV CL,IN_BUF+1
    REP MOVSB

    LEA DX,P_FAM
    CALL GET_INPUT
    MOV SI,OFFSET IN_BUF+2
    MOV DI,OFFSET BUFFER+17
    MOV CL,IN_BUF+1
    REP MOVSB

    LEA DX,P_WAT
    CALL GET_INPUT
    MOV SI,OFFSET IN_BUF+2
    MOV DI,OFFSET BUFFER+25
    MOV CL,IN_BUF+1
    REP MOVSB

    LEA DX,P_FLO
    CALL GET_INPUT
    MOV SI,OFFSET IN_BUF+2
    MOV DI,OFFSET BUFFER+33
    MOV CL,IN_BUF+1
    REP MOVSB

    LEA DX,P_PUL
    CALL GET_INPUT
    MOV SI,OFFSET IN_BUF+2
    MOV DI,OFFSET BUFFER+41
    MOV CL,IN_BUF+1
    REP MOVSB

    MOV BYTE PTR BUFFER+50,0DH
    MOV BYTE PTR BUFFER+51,0AH
    RET
INPUT_FIELDS ENDP

PREPARE_BUFFER PROC
    MOV AL,' '
    MOV DI,OFFSET BUFFER
    MOV CX,52
    REP STOSB
    MOV AL,TEMP_SR
    MOV BUFFER[0],AL
    RET
PREPARE_BUFFER ENDP

GET_INPUT PROC
    MOV AH,09H
    INT 21H
    MOV AH,0AH
    LEA DX,IN_BUF
    INT 21H
    RET
GET_INPUT ENDP

FILE_APPEND PROC
    MOV AH,3DH
    MOV AL,2
    LEA DX,FILENAME
    INT 21H
    JNC SEEK

    MOV AH,3CH
    MOV CX,0
    LEA DX,FILENAME
    INT 21H
    MOV HANDLE,AX

    MOV AH,40H
    MOV BX,HANDLE
    MOV CX,HEAD_LEN
    LEA DX,HEADER
    INT 21H
    JMP WRITE

SEEK:
    MOV HANDLE,AX
    MOV AH,42H
    MOV AL,2
    MOV BX,HANDLE
    XOR CX,CX
    XOR DX,DX
    INT 21H

WRITE:
    MOV AH,40H
    MOV BX,HANDLE
    MOV CX,52
    LEA DX,BUFFER
    INT 21H
    MOV AH,3EH
    MOV BX,HANDLE
    INT 21H
    RET
FILE_APPEND ENDP

CHECK_DUPLICATE PROC
    MOV AH,3DH
    MOV AL,0
    LEA DX,FILENAME
    INT 21H
    JC NO_DUP
    MOV HANDLE,AX

    MOV AH,42H
    MOV AL,0
    MOV BX,HANDLE
    XOR CX,CX
    MOV DX,HEAD_LEN
    INT 21H

CHK:
    MOV AH,3FH
    MOV BX,HANDLE
    MOV CX,52
    LEA DX,BUFFER
    INT 21H
    CMP AX,0
    JE NO_DUP_CLOSE

    MOV AL,BUFFER[0]
    CMP AL,TEMP_SR
    JE DUP

    JMP CHK

DUP:
    STC
    JMP CLOSE

NO_DUP_CLOSE:
    CLC
CLOSE:
    MOV AH,3EH
    MOV BX,HANDLE
    INT 21H
    RET

NO_DUP:
    CLC
    RET
CHECK_DUPLICATE ENDP

END MAIN
