/********************************************************************************
** Copyright DATASUL S.A. (1997)
** Todos os Direitos Reservados.
**
** Este fonte e de propriedade exclusiva da DATASUL, sua reproducao
** parcial ou total por qualquer meio, so podera ser feita mediante
** autorizacao expressa.
*******************************************************************************/
/*
** ccapi380 - Definicao Temp-tables
*/

DEFINE TEMP-TABLE ttTributosRT NO-UNDO
    FIELD numero-ordem  LIKE cotacao-item.numero-ordem
    FIELD cod-emitente  LIKE cotacao-item.cod-emitente
    FIELD it-codigo     LIKE cotacao-item.it-codigo
    FIELD seq-cotac     LIKE cotacao-item.seq-cotac
    FIELD nom-trib      AS CHARACTER
    FIELD cod-campo     AS CHARACTER
    FIELD cod-conteudo  AS CHARACTER.


/* ccapi380.i */
