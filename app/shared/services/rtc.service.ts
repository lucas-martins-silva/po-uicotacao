import { Injectable } from '@angular/core';
import { HttpClient } from '@angular/common/http';
import { Observable } from 'rxjs';
import { TotvsResponse } from 'dts-backoffice-util';

interface RtcResponse {
  lRTC: boolean;
}

/** Campo de um tributo: entrada do cálculo, retorno da sugestão e dos tributos salvos. */
export interface RtcTaxInput {
  taxName: string;    // CBS | IBS UF | IBS Mun | IS (ou NATUREZA nos tributos salvos)
  fieldCode: string;  // cod-campo (ALIQUOTA, ALIQ RED, ...)
  value: string;      // cod-conteudo
}

/** Corpo da requisição de cálculo / gravação. */
export interface RtcCalculateRequest {
  orderId: number | string;
  vendorId: number | string;
  itemCode: string;
  quotationSeq: number | string;
  operationNature: string;
  vendorPrice: number;
  taxes: RtcTaxInput[];
  /** true: grava o resultado em cotacao-item-trib (após salvar a cotação). Padrão: só calcula. */
  persist?: boolean;
}

/** Uma linha devolvida pela ccapi380: tributo + campo + conteúdo. */
export interface RtcTaxRow extends RtcTaxInput {
  orderId: number;
  vendorId: number;
  itemCode: string;
  quotationSeq: number;
}

@Injectable({ providedIn: 'root' })
export class RtcService {
  private apiUrl = '/api/ccp/v1/quotationProcess/rtc';
  private apiUrlCalculate = '/api/ccp/v1/quotationProcess/calculatertc';
  private apiUrlRates = '/api/ccp/v1/quotationProcess/rtcrates';
  private apiUrlSaved = '/api/ccp/v1/quotationProcess/rtcsaved';

  constructor(private http: HttpClient) {}

  getRtcStatus(): Observable<TotvsResponse<RtcResponse>> {
    return this.http.get<TotvsResponse<RtcResponse>>(this.apiUrl);
  }

  /** Calcula (persist ausente) ou calcula e grava (persist: true). */
  calculateTaxes(body: RtcCalculateRequest): Observable<TotvsResponse<RtcTaxRow>> {
    return this.http.post<TotvsResponse<RtcTaxRow>>(this.apiUrlCalculate, body);
  }

  /** Alíquotas sugeridas pela natureza (Relacionamento x Tributo, via imapi017). */
  suggestRates(
    orderId: number | string,
    vendorId: number | string,
    itemCode: string,
    operationNature: string
  ): Observable<TotvsResponse<RtcTaxInput>> {
    return this.http.get<TotvsResponse<RtcTaxInput>>(
      this.buildUrl(this.apiUrlRates, [orderId, vendorId, itemCode, operationNature])
    );
  }

  /** Tributos gravados em cotacao-item-trib (inclui a linha NATUREZA). */
  getSavedTaxes(
    orderId: number | string,
    vendorId: number | string,
    itemCode: string,
    quotationSeq: number | string
  ): Observable<TotvsResponse<RtcTaxInput>> {
    return this.http.get<TotvsResponse<RtcTaxInput>>(
      this.buildUrl(this.apiUrlSaved, [orderId, vendorId, itemCode, quotationSeq])
    );
  }

  private buildUrl(base: string, parts: Array<string | number>): string {
    return [base, ...parts.map((part) => encodeURIComponent(String(part)))].join('/');
  }
}
