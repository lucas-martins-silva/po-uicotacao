import { Injectable } from '@angular/core';
import { RtcTaxInput } from './rtc.service';

/** Estado dos tributos RTC de UMA cotação (linha da tabela) durante a edição. */
export interface RtcQuotationState {
  operationNature: string;
  /** Cópia dos campos da tela (rtcTaxes). */
  taxes: Record<string, Record<string, any>>;
  /** Campos de entrada já no formato do backend (calculados no momento em que o estado foi guardado). */
  inputs: RtcTaxInput[];
}

/**
 * Guarda o estado dos tributos RTC por cotação, entre a tela principal e o modal de
 * complementos. Fica fora das linhas da tabela para não ir junto no corpo dos serviços padrão.
 */
@Injectable({ providedIn: 'root' })
export class RtcStateService {
  private states = new Map<string, RtcQuotationState>();

  /** A sequência da cotação pode mudar durante o salvamento (setDefaults), então a chave
   *  é fixada na linha (por referência) antes de abrir o modal. */
  private boundKeys = new WeakMap<object, string>();

  /** Chave de uma cotação: ordem | fornecedor | item | sequência. */
  keyOf(quotation: { purchaseRequisition: any; vendor: any; item: any; seqQuotation: any }): string {
    return `${quotation.purchaseRequisition}|${quotation.vendor}|${quotation.item}|${quotation.seqQuotation}`;
  }

  /** Fixa a chave atual na linha. Chame na tela principal, antes de abrir o modal. */
  bindKey(quotation: any): void {
    this.boundKeys.set(quotation, this.keyOf(quotation));
  }

  /** Chave fixada por bindKey; se não houver, usa a chave atual. */
  keyOfBound(quotation: any): string {
    return this.boundKeys.get(quotation) ?? this.keyOf(quotation);
  }

  get(key: string): RtcQuotationState | undefined {
    return this.states.get(key);
  }

  set(key: string, state: RtcQuotationState): void {
    this.states.set(key, state);
  }

  clear(): void {
    this.states.clear();
  }
}