import { LightningElement, api, wire, track } from 'lwc';

export default class LwcSalesViewRowContracted extends LightningElement {
    
    @api key;
    @api item;
    @track selectedDistType = null;
    @track showDistributionComp = false;

    showDistribution() {
                const productCode = this.item?.ProductCode?.toLowerCase() || '';
                if (productCode.includes('local')) {
                  this.selectedDistType = 'Local';
                } else if (productCode.includes('outbound')) {
                  this.selectedDistType = 'Outbound';
                } else {
                this.selectedDistType = null; // Show all
                }
        this.showDistributionComp = true;
    }

    hideDistribution() {
        this.showDistributionComp = false;
    }
    get AccountIdUrl(){
        if (this.item.AccountId)
            return '/' + this.item.AccountId;
    }
    get AdReqIdUrl(){
        if (this.item.firstAdReq)
            return '/' + this.item.firstAdReq.CaseId;
    }
    get ContractIdUrl(){
        if (this.item.ContractId)
            return '/' + this.item.ContractId;
    }
    get clientName(){
        var clientName;
        clientName = this.item.AccountName;
        return clientName.substring(0,20);
    }
    get distversionsFound(){
        console.log('this.distversions:' + JSON.stringify(this.item.distversions));
        if ( this.item.distversions === 'undefined' )
            return false;
        else
            return this.item.distversions.length > 0;
    }
    get distVersionsWithUrl() {
        if (!this.item || !this.item.distversions) {
            return [];
        }
    
        return this.item.distversions
            .map(ver => {
                // Filter dist entries by selectedDistType 
                const filteredDist = this.selectedDistType
                    ? ver.dist.filter(d => d.distType === this.selectedDistType)
                    : ver.dist;
    
                // Only return versions with matching dist rows
                if (filteredDist.length > 0) {
                    return {
                        ...ver,
                        dist: filteredDist,
                        caseUrl: ver.caseId ? `/lightning/r/Case/${ver.caseId}/view` : null
                    };
                }
    
                return null; // Skip versions with no matching rows
            })
            .filter(ver => ver !== null); // Remove nulls
    }

       
  
    
}