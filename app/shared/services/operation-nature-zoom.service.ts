import { Injectable } from '@angular/core';
import { HttpClient, HttpParams } from '@angular/common/http';
import { PoLookupFilter, PoLookupFilteredItemsParams } from '@po-ui/ng-components';
import { Observable, map } from 'rxjs';

export interface OperationNature {
  code: string;            // nat-operacao
  description: string;     // denominacao
  narrative?: string;      // narrativa
  icmsRate?: number;       // aliquota-icm
  situationCode?: number;  // cd-situacao
  type?: number;           // tipo
  icmsTaxCode?: number;    // cd-trib-icm
  ipiTaxCode?: number;     // cd-trib-ipi
  cfop?: string;           // cod-cfop
}

@Injectable()
export class OperationNatureZoomService implements PoLookupFilter {

  private readonly apiUrl = '/dts/datasul-rest/resources/dbo/inbo/boin245';

  private readonly fields = [
    'nat-operacao', 'denominacao', 'narrativa', 'aliquota-icm',
    'cd-situacao', 'tipo', 'cd-trib-icm', 'cd-trib-ipi', 'cod-cfop'
  ].join(',');

  constructor(private http: HttpClient) { }

  getFilteredItems(params: PoLookupFilteredItemsParams): Observable<any> {
    const page = params.page ?? 1;
    const pageSize = params.pageSize ?? 20;
    const text = this.sanitize(params.filter);

    let httpParams = new HttpParams()
      .set('fields', this.fields)
      .set('start', String((page - 1) * pageSize))
      .set('limit', String(pageSize));

    // Mesmo filtro do applyFilter do portal-factories.js
    if (text) {
      httpParams = httpParams.set(
        'where',
        `natur-oper.nat-operacao MATCHES ('${text}*') OR natur-oper.denominacao MATCHES ('*${text}*')`
      );
    }

    return this.http.get<any>(this.apiUrl, { params: httpParams }).pipe(
      map(data => {
        const items = this.toItems(data);
        return {
          items,
          hasNext: data?.hasNext ?? items.length === pageSize
        };
      })
    );
  }

  getObjectByValue(value: string): Observable<OperationNature> {
    const httpParams = new HttpParams()
      .set('fields', this.fields)
      .set('where', `natur-oper.nat-operacao = '${this.sanitize(value)}'`);

    return this.http.get<any>(this.apiUrl, { params: httpParams }).pipe(
      map(data => this.toItems(data)[0])
    );
  }

  /** O retorno do DBO pode vir como array direto ou como { items: [] }. */
  private toItems(data: any): OperationNature[] {
    const list: any[] = Array.isArray(data) ? data : (data?.data ?? data?.items ?? []);
    return list.map(item => this.toOperationNature(item));
  }

  private toOperationNature(item: any): OperationNature {
    return {
      code: item['nat-operacao'],
      description: item['denominacao'],
      narrative: item['narrativa'],
      icmsRate: item['aliquota-icm'],
      situationCode: item['cd-situacao'],
      type: item['tipo'],
      icmsTaxCode: item['cd-trib-icm'],
      ipiTaxCode: item['cd-trib-ipi'],
      cfop: item['cod-cfop']
    };
  }

  /** O texto entra numa cláusula where; remove aspas e caracteres de escape do Progress. */
  private sanitize(value: string): string {
    return (value ?? '').toString().replace(/['"~\\]/g, '').trim();
  }
}