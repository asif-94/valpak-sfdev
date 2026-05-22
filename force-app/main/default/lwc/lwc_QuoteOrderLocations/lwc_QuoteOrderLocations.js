import { LightningElement, api, track, wire } from 'lwc';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';
import { refreshApex } from '@salesforce/apex';
import { getRecord } from 'lightning/uiRecordApi';
import getExistingOrderLocations from '@salesforce/apex/QuoteOrderLocationsController.getExistingOrderLocations';
import getAvailableLocations from '@salesforce/apex/QuoteOrderLocationsController.getAvailableLocations';
import getQuoteLineOptions from '@salesforce/apex/QuoteOrderLocationsController.getQuoteLineOptions';
import updateQuoteLocationBased from '@salesforce/apex/QuoteOrderLocationsController.updateQuoteLocationBased';
import updateOrderLocations from '@salesforce/apex/QuoteOrderLocationsController.updateOrderLocations';



const colLocations = [
    {label: 'Location Name',
        fieldName: 'locationLink',
        type: 'url',
        typeAttributes: { label: { fieldName: 'Location_Name' }, target: '_blank' },sortable: false  },
    { label: 'Address Street', fieldName: 'Location_Street' ,sortable: "false"},
    { label: 'Address City', fieldName: 'Location_City' ,sortable: "false"},
    { label: 'Address State', fieldName: 'Location_State' ,sortable: "false"},
    { label: 'Address Zip', fieldName: 'Location_Zip' ,sortable: "false"}, 
    { label: 'Is Valid Address', fieldName: 'Address_Valid' ,sortable: "false"},
    { label: 'Status', fieldName: 'Location_Status' ,sortable: "false"}, 
];


const colQuoteLineLocations = [
    { label: 'Product Code', fieldName: 'Franchise' ,sortable: "true"},
    { label: 'Service Date', fieldName: 'Franchise' ,sortable: "true"},
    { label: 'SLH', fieldName: 'MarketId' ,sortable: "true"},
    { label: 'Location Name', fieldName: 'Franchise' ,sortable: "true"},
    { label: 'Address Street', fieldName: 'MarketId' ,sortable: "true"},
    { label: 'Address City', fieldName: 'AccountName' ,sortable: "true"},
    { label: 'Address State', fieldName: 'ClientExtId' ,sortable: "true"},
    { label: 'Address Zip', fieldName: 'TargetName' ,sortable: "true"},
];

const columnsErr = [
    { label: 'Name', fieldName: 'Name', initialWidth: 100},
    { label: 'Error', fieldName: 'ErrorDetails', initialWidth: 1000},
];

const quoteFields = ['SBQQ__Quote__c.SBQQ__Status__c', 'SBQQ__Quote__c.ZVP_Location_Based_Deal__c'];


export default class Lwc_QuoteOrderLocations extends LightningElement {
 
    wiredResults;  //refresh data programmatically
    @api recordId;
    @track quote;
    @track quoteStatus;
    @track locationBasedDeal;
    
    @track colLocations = colLocations;
    @track colQuoteLineLocations = colQuoteLineLocations;
    @track columnsErr = columnsErr;  

    @track currSelectedRecords = [];
    @track selectedRows = [];
    @track availLocations = [];
    @track displayAvailLoc = [];
    @track existOrderLocations = [];
    @track slhExistOrderLocations = [];
    @track desiredOrderLocations = [];
    
    @track l_quoteLineOptions;
    @track QuoteLineOptions;
    @track maxSelections = 1;
    @track effectiveQuantity = 0;
    @track locationEligible = false; 
    @track optionsLoaded = false;
    @track availLocLoaded = false;
    @track quoteLineValue;
    @track clientCopies = [];
    @track useSameAddress = false;
    @track selectedRowsLoaded = false;
    @track recordsCount = 0;
    @track error;
    @track updatedQuote;
    @track updateReturn;
    @track bShowModal = false;
    @track isModalOpen = false;
    @track loaded = true;
    @track existLocationsLoaded = false;
    @track toggled = true;
    @track availLocOnAccount = false;
    @track filteredResults = [];
   

/**********************************************************************************************
 * Get Data
 **********************************************************************************************/
    @wire(getAvailableLocations, { quoteId: '$recordId' })
    wiredAvailLoc(value) {
        this.wiredResults = value;
        const { data, error } = value;
        if(data) {
        
            let tempRecs = [];
                data.forEach( ( record ) => {
                    let tempRec = Object.assign( {}, record );  
                    tempRec.Location_Id = tempRec.LocationId;
                    tempRec.Location_Name = tempRec.Location.Name;
                    tempRec.Location_Street = tempRec.Location.VisitorAddress.Street;
                    tempRec.Location_City = tempRec.Location.VisitorAddress.City;
                    tempRec.Location_State = tempRec.Location.VisitorAddress.State;
                    tempRec.Location_Zip = tempRec.Location.VisitorAddress.PostalCode;
                    tempRec.Address_Valid = tempRec.Location.VisitorAddress.ZVP_is_Good_Address__c;
                    tempRec.Location_Status = tempRec.Location.ZVP_Status__c;

                    tempRecs.push( tempRec );
                    
                });
                this.availLocations = tempRecs;      
                if(this.toggled){
                    this.displayAvailLoc = this.availLocations.filter(r => r.Location_Status == 'Active');
                    this.displayAvailLoc = this.displayAvailLoc.map(alloc => ({
                        ...alloc,
                   locationLink:'/'+alloc.LocationId,
                        
                    }));

                }else{
                    this.displayAvailLoc = this.availLocations;
                    this.displayAvailLoc = this.displayAvailLoc.map(alloc => ({
                        ...alloc,
                   locationLink:'/'+alloc.LocationId,
                        
                    }));
                }
                        
            this.availLocLoaded = true;
            console.log('availLocations.length: ' + this.availLocations.length);
            if(this.availLocations.length>0) this.availLocOnAccount = true;
            this.error = undefined;       
            console.log('available locations returned');
        }
        if(error) {
            console.log('getAvailableLocations error: ' + JSON.stringify(error));
            this.error = error;
            this.availLocLoaded = true;
            this.availLocations = [];
   
        }
    }

    @wire(getRecord, { recordId: '$recordId', fields: quoteFields })
    wiredQuote({ error, data }) {
      if (error) {
        let message = "Unknown error";
        if (Array.isArray(error.body)) {
          message = error.body.map((e) => e.message).join(", ");
        } else if (typeof error.body.message === "string") {
          message = error.body.message;
        }
        console.log('quote error: ' + message);
      } else if (data) {
        console.log('quote returned');
        this.quote = data;
        this.quoteStatus = this.quote.fields.SBQQ__Status__c.value;
        this.locationBasedDeal = this.quote.fields.ZVP_Location_Based_Deal__c.value ;
      }
    }

    @wire(getQuoteLineOptions, { quoteId: '$recordId' })
    wiredQuoteLineOptions({ error, data }) {
        if (data) {
            try {
                this.l_quoteLineOptions = data; 
                let options = [];
                    
                for (var key in data) {
                    options.push({ label: data[key].details, value: data[key].slhId, effQty: data[key].effQty  });
                }
                this.QuoteLineOptions = options;
                this.quoteLineValue = options[0].value;
                this.effectiveQuantity = options[0].effQty;
                this.locationEligible = true;
                this.optionsLoaded = true;
                if(this.existLocationsLoaded) this.getPresetRows(); //called in both as need quote line options and existing loaded
                console.log('quote line options returned');

            } catch (error) {
                console.error('getQuoteLineOptions error here', error);
                this.optionsLoaded = true;
                this.error = error;
                this.locationEligible = false;
            }
        } else if (error) {
            console.error('getQuoteLineOptions error here', error);
            this.optionsLoaded = true;
            this.locationEligible = false;
            this.error = error;
        }
    }

    @wire(getExistingOrderLocations, { quoteId: '$recordId' })
    wiredExistingLocations(value) {
        this.wiredResults = value;
        const { data, error } = value;
        if (data) {
            try {
                this.existLocations = data; 
                
            } catch (error) {
                console.error('getExistingLocations error here', error);
                this.error = error;
            }
            this.existLocationsLoaded = true;
            if(this.optionsLoaded) this.getPresetRows(); //called in both as need quote line options and existing loaded
            console.log('existing locations returned');
        } else if (error) {
            console.error('getExistingLocations error here', error);
            this.error = error;
            this.existLocationsLoaded = true;
        }
    }
    
    
    get isClientCopy(){
        return this.quoteLineValue != 'CCO Deal';
    }

    get readOnly(){
        //not draft quote OR CCO that is not a location based deal OR effective qty = 0 aka no change on amendment
        console.log('this.quoteStatus: ' + this.quoteStatus);
        console.log('this.isClientCopy: ' + this.isClientCopy);
        console.log('this.locationBasedDeal: ' + this.locationBasedDeal);
        console.log('this.effectiveQuantity: ' + this.effectiveQuantity);
        return this.quoteStatus != 'Draft' || (!this.isClientCopy && !this.locationBasedDeal) ||  this.effectiveQuantity == 0; 
    }

    get locBasedCheckReadOnly(){
        console.log('this.quoteStatus: ' + this.quoteStatus);
        return this.quoteStatus != 'Draft';
    }

    get showTable(){
        return this.quote && this.availLocLoaded && this.existLocationsLoaded && this.availLocOnAccount && this.locationEligible;
    }

    get showLocBased(){
        return this.quote && !this.isClientCopy;
    }
/**********************************************************************************************
 * Picklist change
 **********************************************************************************************/
    handleQuoteLineComboChange(event){
        console.log('handleQuoteLineComboChange');
        console.log(event.target.value);
    
        this.filteredResults = this.QuoteLineOptions.filter(r => r.value == event.target.value);
        console.log('effqty: ' + this.filteredResults[0].effQty);


        this.useSameAddress = false;
        this.quoteLineValue = event.detail.value;
        this.effectiveQuantity = this.filteredResults[0].effQty
        this.getPresetRows();

    }

    changeToggle(event){
        this.toggled = event.target.checked;
        console.log('this.toggled: ' + this.toggled);
        
        if(this.toggled){
            this.displayAvailLoc = this.availLocations.filter(r => r.Location_Status == 'Active');
        }else{
            this.displayAvailLoc = this.availLocations;
        }
    }

    getPresetRows(){
        console.log('getPresetRows');
        this.loaded = false;
        this.selectedRowsLoaded = false;
        console.log('this.quoteLineValue: ' + this.quoteLineValue);
 
        if(this.quoteLineValue=='CCO Deal'){
            this.maxSelections = 1000;
            this.slhExistOrderLocations = this.existLocations.filter(r => r.ProductCode == 'CL-CCODEAL');
        }else{
            this.maxSelections = 1;
            this.slhExistOrderLocations = this.existLocations.filter(r => r.slhId == this.quoteLineValue);
        }
        
        //change selectedRows
        let locationSet = new Set();
        this.slhExistOrderLocations.forEach((item) => {
            console.log('slhExistOrderLocations: ' + item.LocationId);
            if (!locationSet.has(item.LocationId)) { 
                locationSet.add(item.LocationId); 
            }
        });
        this.selectedRows = [...locationSet]; 
        this.currSelectedRecords = this.selectedRows;
        this.recordsCount = this.currSelectedRecords.length;
        console.log('selected rows size: ' + this.selectedRows.length);
        this.selectedRowsLoaded = true;
        this.loaded = true;
    }

/**********************************************************************************************
 * Location selection change
 **********************************************************************************************/
    getSelectedRecords(event) {
        console.log('getSelectedRecords');
        // getting selected rows
        const selectedRows = event.detail.selectedRows;

        this.recordsCount = event.detail.selectedRows.length;

        // this set eliminates the duplicates if any
        let ftIds = new Set();

        // getting selected record id
        for (let i = 0; i < selectedRows.length; i++) {
            ftIds.add(selectedRows[i].Location_Id);
        }

        // coverting to array
        this.currSelectedRecords = Array.from(ftIds);

        window.console.log('currSelectedRecords ====> ' +this.currSelectedRecords);
    }


    handleCheckboxAddressChange(event){
        this.useSameAddress = event.target.checked;        
        console.log("useSameAddress: " + event.target.checked);
    }

    handleCheckboxLocationBasedChange(event){
        this.locationBasedDeal = event.target.checked;
        console.log('handleCheckboxLocationBasedChange this.locationBasedDeal: ' + this.locationBasedDeal);

        this.updateQuoteLocationFlag();    
        
    }

    async updateQuoteLocationFlag(){
        console.log('updateQuoteLocationFlag');
        
        try{
            this.updatedQuote = await updateQuoteLocationBased({ quoteId: this.recordId, locationBased: this.locationBasedDeal });
            this.error = undefined;
        }catch(error){
            this.updatedQuote = undefined;
            this.error = error;
        }

    }


/**********************************************************************************************
 * Buttons
 **********************************************************************************************/    

    handleSaveButtonClick(){

        console.log('Save Clicked');

        console.log(this.currSelectedRecords);
        if (this.recordsCount == 0){
            const evt = new ShowToastEvent({
                variant:'error',
                title: 'Update Locations',
                message: 'No Locations Selected',
            });
            this.dispatchEvent(evt);
            return;
        }
       
        console.log('Update in Progress...');

        this.loaded = false;

        updateOrderLocations({slhId: this.quoteLineValue, selectedRecords: this.currSelectedRecords, quoteId: this.recordId, useSameAddress: this.useSameAddress })
            .then(result => {
                this.updateReturn = result;
                this.error = undefined;
                this.loaded = true;
                if(this.updateReturn.length > 0){
                    this.bShowModal = true;
                    
                }
                else {
                    console.log('update success');
                    
                }
                
                this.refreshData();
    
            })
            .catch(error => {
                this.updateReturn = undefined;
                this.error = error;
                this.loaded = true;
         
            });

    }

    refreshData(){
        console.log('refresh data');
        this.selectedRecords = [];
        refreshApex(this.wiredResults);
    }

    //Errors
    closeModal() {    
        // to close modal window set 'bShowModal' tarck value as false
        this.bShowModal = false;
        this.updateReturn = undefined;
    }
}