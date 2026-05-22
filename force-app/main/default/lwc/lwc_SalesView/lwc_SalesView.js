import {LightningElement, track, api, wire} from 'lwc';
import { createLogger } from 'c/logger';
//import { getRecord, getFieldValue } from 'lightning/uiRecordApi';
import timezone from '@salesforce/i18n/timeZone';
import { CurrentPageReference } from "lightning/navigation";
import getContractedSales from '@salesforce/apex/SalesViewController.getContractedSales';
import getInprogressSales from '@salesforce/apex/SalesViewController.getInprogressSales';
import getadReqData from '@salesforce/apex/SalesViewController.getadReqData';
import getMailingSales from '@salesforce/apex/SalesViewController.getMailingSales';
import getMagazineSummary from '@salesforce/apex/SalesViewController.getMagazineSummary';
import getMagazineAllocation from '@salesforce/apex/SalesViewController.getMagazineAllocation';
import getUsers from '@salesforce/apex/SalesViewController.getUserOptions';
import getEnvelopeSummary from '@salesforce/apex/SalesViewController.getEnvelopeSummary';
import getEnvelopeDetails from '@salesforce/apex/SalesViewController.getEnvelopeDetails';
import getMagazineAvailability from '@salesforce/apex/SalesViewController.getMagazineAvailability';
import magazineBookCloseOpen from '@salesforce/apex/SalesViewController.magazineBookCloseOpen';
import hasBookclosingPermission from '@salesforce/customPermission/Allow_Magazine_Book_Closing';

export default class Lwc_SalesView extends LightningElement {
    @track callfromUrlParameters = false;
    @api flexipageRegionWidth;
    @track localTimeZone = timezone;
    @track showControlPanel = "1";
    loaded = true;
    @track chosenFranchiseId;
    @track chosenFranchise;
    @track chosenProductGroup = 'All';
    @track chosenPromo = 'All';
    @track chosenOpRegion = 'All';
    @track chosenmyOption = 'MyAccounts';
    @track chosenViewType = 'AdRequest';    // Default View
    @track contractedSales;
    @track visiblecontractedSales;
    @track inProgressSales;
    @track visibleinProgressSales;
    @track adRequests;
    @track visibleadRequests;
    @track mailingSales;
    @track visiblemailingSales;
    @track magazineSummary;
    @track magazineAvailability;
    @track envelopeSummary;
    @track visiblemagazineSummary;
    @track visiblemagazineAvailability;
    @track visibleenvelopeSummary;
    @track magazineAllocation;
    @track visiblemagazineAllocation;
    //@track visiblemagazinePendingAllocation;
    @track envelopeDetails;
    @track visibleenvelopeDetails;
    @api fromDate = this.getDate(-3);
    @api toDate = this.getDate(15);
    @track sortDirection ;
    @track error
    @track message 
    @track UserOptions;
    @track selectedUsers = [];
    @track showCompleted = false;
    @track contractedSalesTotal = 0;
    @track searchKey;
    @track searchTitle='Search';
    @track FromLabel='Art Deadline From';
    @track inProgressSalesTotal = 0;
    @track coverType = 'All';
    @track adRequestStatus = 'All';
    @track userHasBookClosingPerm = false;
    @track magazineBookCloseResultsmode = false;
    @track bookStatus = 'All';
    @track mailingMarket = 'All';

    logger;
    sessionId;

    @track prodGroupOptions = [{value:'All', label:'All'},
        {value:'Coupon', label:'Coupon'},
        {value:'Flyer', label:'Flyer'},
        {value:'Circular', label:'Circular'},
        {value:'PlusOne', label:'PlusOne'},
        {value:'OnPak', label:'OnPak'},
        {value:'Digital', label:'Digital'},
        {value:'Solo', label:'Solo'},
        {value:'Clipp OnPage', label:'Clipp OnPage'},
        {value:'Clipp OffPage', label:'Clipp OffPage'},
        {value:'Clipp LDP', label:'Clipp LDP'},
        {value:'Clipp Digital', label:'Clipp Digital'},
        {value:'Other', label:'Other'}];
    @track promoOptions = [{value:'All', label:'All'},
            {value:'Charity', label:'Charity'},
            {value:'Dining', label:'Dining'},
            {value:'Entertainment/Retail', label:'Entertainment/Retail'},
            {value:'Standard', label:'Standard'},
            {value:'Frequency Incentive', label:'Frequency Incentive'},
            {value:'Valpak Piece', label:'Valpak Piece'},
            {value:'CCO', label:'CCO'}];

    @track opRegionOptions = [{value:'All', label:'All'},
            {value:'Atlantic', label:'Atlantic'},
            {value:'Central', label:'Central'},
            {value:'Florida-Louisiana', label:'Florida-Louisiana'},
            {value:'Midwest', label:'Midwest'},
            {value:'Northeast', label:'Northeast'},
            {value:'Ohio-Pennsylvania', label:'Ohio-Pennsylvania'},
            {value:'Southeast', label:'Southeast'},
            {value:'West', label:'West'},
            //{value:'Mountain Southwest', label:'Mountain Southwest'},
            {value:'Other', label:'Other'}];
    @track myOptions = [
                {value:'MyAccounts', label:'My Accounts'},
                {value:'MyReports', label:'My Reports'},
                {value:'All', label:'All'}];

        @track coverTypes = [
    {value:'All', label:'All'},
    {value:'FrontCover', label:'Front Cover'},
    {value:'BackCover', label:'Back Cover'},
    {value:'CardWrap', label:'Card Wrap'}];

    @track adRequestStatusOptions = [
    {value:'All', label:'All Open Cases'},
    {value:'Open & Completed', label:'Open & Completed'},
    {value:'Pending Rep Action', label:'Pending Rep Action'},
    {value:'Working', label:'Working'},
    {value:'Hold', label:'Hold'},
    {value:'Proof Out', label:'Proof Out'},
    {value:'Completed', label:'Completed'},
    {value:'Canceled', label:'Canceled'}];

    @track viewTypeOptions = [
            { value: 'AdRequest',label: 'AdRequest'  },
            { value: 'Quote',label: 'Quote (Pending Sales)' },
            { value: 'Contract' , label: 'Contract (Accepted Sales)'},
            { value: 'Mailing' , label: 'Mailing (Accepted Distribution)'},
            { value: 'Magazine' , label: 'Magazine Summary'},
            { value: 'Allocation' , label: 'Magazine Allocation'},
            { value: 'CoverAvailability' , label: 'Inventory Availability'}, // CP 11/5
            { value: 'EnvelopeSummary' , label: 'Envelope Summary'},
            { value: 'EnvelopeDetails' , label: 'Envelope Details'} //CP
           
            ];
    @track bookStatusOptions = [
        { label: 'All', value: 'All' },
        { label: 'Open', value: 'Open' },
        { label: 'Re-Open', value: 'Re-Open' },
        { label: 'Closed', value: 'Closed' }
    ];

    @track mailingMarketOptions = [
        { label: 'All', value: 'All' },
        { label: 'My Markets', value: 'MyMarkets' }
    ];

    
    @track currentAllocationSales = []; // Data to pass to the child LWC - lwcMagazineAllocationTable
    @track pendingAllocationSales = []; // Data to pass to the child LWC - lwcMagazinePendingSalesTable
    isPendingSaleExist = true;
    @track currentEnvelopeDetails = []; // Data to pass to the child LWC - lwcEnvelopeDetailsTable
    isShowbyJob = false;
    @track isLoading = false;

    @wire(CurrentPageReference)
                getStateParameters(currentPageReference) {
                if (currentPageReference) {
                    
                    const urlViewType = currentPageReference.state.c__chosenViewType;
                 console.log('URL Parameter Value: ' + urlViewType);
                 if ( urlViewType && urlViewType !== undefined && urlViewType !== null){
                    this.chosenViewType = urlViewType ? urlViewType : this.chosenViewType;
                    this.chosenmyOption = 'All';
                    
                    this.searchKey = currentPageReference.state.c__searchKey;
                    this.fromDate = currentPageReference.state.c__fromDate ? currentPageReference.state.c__fromDate : this.fromDate;
                    this.toDate = this.fromDate;

                    this.callfromUrlParameters = true;  // so it will Hide Control Panel and show data table directly
                 }
               
                }
            }
                
    // initialize component
    async connectedCallback() {
       
        this.handleRefresh();

        this.sessionId = crypto.randomUUID(); // Generate a unique session ID
        this.logger = await createLogger();

        //this.logger.info('Logger initialized').addTag('LWC_Init');
        //this.logger.saveLog()
    }

    get contractedSalesPageTotal() {

        let sum = 0;
        if ( this.visiblecontractedSales != undefined ){
        for (let i = 0; i < this.visiblecontractedSales.length; i++) {
            sum += this.visiblecontractedSales[i].TotalPrice;
            }
        }
        return sum;
    }
    get inProgressSalesPageTotal() {

        let sum = 0;
        if ( this.visibleinProgressSales != undefined ){
        for (let i = 0; i < this.visibleinProgressSales.length; i++) {
            sum += this.visibleinProgressSales[i].TotalPrice;
            }
        }
        return sum;
    }
    //------------------------------------------------------------------------------------------//
    
    handleviewType(event) {
        this.chosenViewType = event.target.value;
        console.log('viewtype value:' + this.chosenViewType);
        this.tabList = undefined;//CP -- Refresh the envelope Details when view type change
        if(this.chosenViewType  == 'EnvelopeDetails'){
           this.isShowbyJob = true;
        }
        else{
            this.isShowbyJob = false;
        }

    }

    

     handleChangeCoverType(event) {
        this.coverType = event.target.value;
        console.log('CoverType:' + this.coverType);
        

    }
    handleChangeopRegion(event){
                console.log('Op Region:' + event.target.value);
                this.chosenOpRegion = event.target.value;
                console.log('chosenOpRegion:' + this.chosenOpRegion);
            } 
    handleChangemyOption(event){
                console.log('Op Region:' + event.target.value);
                this.chosenmyOption = event.target.value;
                console.log('chosenmyOption:' + this.chosenmyOption);
            }            

    handleChangeprodGroup(event){
            console.log('Prod Group:' + event.target.value);
            this.chosenProductGroup = event.target.value;
            console.log('chosenProductGroup:' + this.chosenProductGroup);
        }
    handleChangepromo(event){
            console.log('Promo:' + event.target.value);
            this.chosenPromo = event.target.value;
            console.log('chosenPromo:' + this.chosenPromo);
        }
    handlefranchisechange(event) {
            event.preventDefault();
            //this.showControlPanel = "0";
            
            this.chosenFranchiseId = event.detail;
            console.log('franId:' + this.chosenFranchiseId);
        }

    handleRowSelect(event) {
        const { id, checked } = event.detail;
        console.log('Parent Row Select Event: ' + id + ' Checked: ' + checked);
        this.magazineSummary = this.magazineSummary.map(item => {
            if (item.Id === id) {
                return { ...item, isSelected: checked };
            }
            return { ...item };
        });
    }
    handlesetPages(event){
        const { id, value } = event.detail;
        console.log('Parent Set Pages Event: ' + id + ' Set Pages: ' + value);
        this.magazineSummary = this.magazineSummary.map(item => {
            if (item.Id === id) {
                return { ...item, setPages: value };
            }
            return { ...item };
        });
    
    }
    
    handleSelectAll(event) {
        const checked = event.target.checked;
        this.isAllSelected = checked;

        this.magazineSummary = this.magazineSummary.map(item => {
            return { ...item, isSelected: checked };
        });
    }

    handleCloseBooks() {
       

        this.MagazinebookCloseOpen('Close');
    }
    handleReopenBooks() {
         

        this.MagazinebookCloseOpen('Re-Open');
    }
    handleValidateBooks() { 
        this.MagazinebookCloseOpen('Validate');
    }
    handleSetPageCounts() {
         this.MagazinebookCloseOpen('SetPages');
    }

    handleRefresh(){
        this.contractedSales = undefined;
        this.inProgressSales = undefined;
        this.adRequests = undefined;
        this.mailingSales = undefined;
        this.magazineSummary = undefined;
        this.magazineAvailability = undefined;
        this.magazineAllocation = undefined;
        this.envelopeSummary = undefined;
        this.tabList = undefined; //CP -- Refresh the envelope Details after clicking View

        this.visiblecontractedSales = undefined;
        this.visibleinProgressSales = undefined;
        this.visibleadRequests = undefined;
        this.visiblemailingSales = undefined;
        this.visiblemagazineSummary = undefined;
        this.visiblemagazineAvailability = undefined;
        this.visiblemagazineAllocation = undefined;
        this.visibleenvelopeSummary = undefined;
       // this.visiblemagazinePendingAllocation = undefined;
        this.userHasBookClosingPerm = false;
        this.magazineBookCloseResultsmode = false;
        this.message = undefined
        this.error = undefined;
        this.showControlPanel = "0";
        switch(this.chosenViewType) {
            case 'Quote':
                
                this.readQuotes();
                break;
            case 'Contract':
               
                this.readContracts();
                break;
            case 'AdRequest':
                     
                    this.readAdreqs();
                    break;
            case 'Mailing':
                   
                    this.readMailing();
                    break;                    
            case 'Magazine':
                     
                    this.readMagazineSummary();
                    break;
            case 'CoverAvailability':
            
                    this.readMagazineAvailability();
                    break;
            case 'Allocation':
                    
                    this.readAllocationData();
                    break; 
            case 'EnvelopeSummary':
                    
                    this.readEnvelopeSummary();
                    break;                   
        
         case 'EnvelopeDetails': //CP
                    
                    this.readEnvelopeDetails();
                    break;                   
        }
        
    }   // Refresh
//------------------------Contract Data -----------------------------//
    readContracts(){
        this.loaded = false;


        if ((this.chosenFranchiseId == '') ) this.chosenFranchiseId = undefined;

        console.log('FromDate' + this.fromDate);
        console.log('ToDate' + this.toDate);
        getContractedSales({ myOption: this.chosenmyOption, OpRegion: this.chosenOpRegion,
            franId: this.chosenFranchiseId, ProductGroup: this.chosenProductGroup, 
            fromDate:this.fromDate, toDate:this.toDate, selectedUsers : this.selectedUsers,
            Promo:this.chosenPromo, searchKey:this.searchKey })
        .then(result => {
            //console.log('result:' + result);
            console.log('result.length:' + result.length);
            
            this.contractedSales = result;
            
            console.log('contractedSales:' + JSON.stringify(this.contractedSales));
            this.error = undefined;
            this.contractedSalesTotal = 0;
           // if ( this.contractedSales != undefined ){
                for (let i = 0; i < this.contractedSales.length; i++) {
                    this.contractedSalesTotal += this.contractedSales[i].TotalPrice;
                    }
           // }
            this.loaded = true;
        })
        .catch(error => {
            //console.log('error:' + error);
            this.error = error;
            console.log('error:' + JSON.stringify(this.error));
            this.message = JSON.stringify(this.error);
            this.contractedSales = undefined;
            this.loaded = true;
        });
    }   // Read Contracts
//-------------------------Quotes Data ----------------------------------------------------//
    readQuotes(){
        this.loaded = false;

        if ((this.chosenFranchiseId == '') ) this.chosenFranchiseId = undefined;
        
        console.log('FromDate' + this.fromDate);
        console.log('ToDate' + this.toDate);
        getInprogressSales({ myOption: this.chosenmyOption, OpRegion: this.chosenOpRegion,
            franId: this.chosenFranchiseId, ProductGroup: this.chosenProductGroup,
            fromDate:this.fromDate, toDate:this.toDate, selectedUsers : this.selectedUsers,
            Promo:this.chosenPromo, searchKey:this.searchKey })
        .then(result => {
            //console.log('result:' + result);
            console.log('result.length:' + result.length);
            
            this.inProgressSales = result;
            
            console.log('inProgressSales:' + JSON.stringify(this.inProgressSales));
            this.inProgressSalesTotal = 0;
            //if ( this.inProgressSales != undefined ){
                for (let i = 0; i < this.inProgressSales.length; i++) {
                    this.inProgressSalesTotal += this.inProgressSales[i].TotalPrice;
                    }
            //}
            this.error = undefined;
            this.loaded = true;
        })
        .catch(error => {
            //console.log('error:' + error);
            this.error = error;
            console.log('error:' + JSON.stringify(this.error));
            this.message = JSON.stringify(this.error);
            this.inProgressSales = undefined;
            this.loaded = true;
        });
    }   // Read Quotes
//-------------------------Ad Req Data ----------------------------------------------------//
readAdreqs(){
    this.loaded = false;

    if ((this.chosenFranchiseId == '') ) this.chosenFranchiseId = undefined;
    
    console.log('FromDate' + this.fromDate);
    console.log('ToDate' + this.toDate);
    getadReqData({ myOption: this.chosenmyOption, OpRegion: this.chosenOpRegion,
        franId: this.chosenFranchiseId, ProductGroup: this.chosenProductGroup,
        fromDate:this.fromDate, toDate:this.toDate, selectedUsers : this.selectedUsers, 
        adRequestStatus: this.adRequestStatus, searchKey:this.searchKey })
    .then(result => {
        //console.log('result:' + result);
        console.log('result.length:' + result.length);
        
        this.adRequests = result;
        
        console.log('adRequests:' + JSON.stringify(this.adRequests));
        // Sort Ad Req by Due Date Time
        if ( this.adRequest != undefined){
            let parseData = JSON.parse(JSON.stringify(this.adRequests));
            this.adRequests = this.sortData('earliestDeadlineTime','asc',  parseData);
        }
        this.error = undefined;
        this.loaded = true;
    })
    .catch(error => {
        //console.log('error:' + error);
        this.error = error;
        console.log('error:' + JSON.stringify(this.error));
        this.message = JSON.stringify(this.error);
        this.adRequests = undefined;
        this.loaded = true;
    });
}   // Read Ad Reqs    
//-------------------------Mailing Data ----------------------------------------------------//
readMailing(){
    this.loaded = false;

    if ((this.chosenFranchiseId == '') ) this.chosenFranchiseId = undefined;
    
    console.log('FromDate' + this.fromDate);
    console.log('ToDate' + this.toDate);
    getMailingSales({ myOption: this.chosenmyOption, OpRegion: this.chosenOpRegion,
        franId: this.chosenFranchiseId, ProductGroup: this.chosenProductGroup,
        fromDate:this.fromDate, toDate:this.toDate, selectedUsers : this.selectedUsers ,
        Promo:this.chosenPromo, searchKey:this.searchKey, mailingMarket:this.mailingMarket })
    .then(result => {
        //console.log('result:' + result);
        console.log('result.length:' + result.length);
        
        this.mailingSales = result;
        
        console.log('mailingSales:' + JSON.stringify(this.mailingSales));

        this.error = undefined;
        this.loaded = true;
    })
    .catch(error => {
        //console.log('error:' + error);
        this.error = error;
        console.log('error:' + JSON.stringify(this.error));
        this.message = JSON.stringify(this.error);
        this.mailingSales = undefined;
        this.loaded = true;
    });
}   // Read Mailing   
//-------------------------Magazine Summary Data ----------------------------------------------------//
readMagazineSummary(){
    this.loaded = false;
    this.userHasBookClosingPerm = false;
    if ((this.chosenFranchiseId == '') ) this.chosenFranchiseId = undefined;
    
    console.log('FromDate' + this.fromDate);
    console.log('ToDate' + this.toDate);
    getMagazineSummary({ myOption: this.chosenmyOption, OpRegion: this.chosenOpRegion,
        franId: this.chosenFranchiseId, ProductGroup: this.chosenProductGroup,
        fromDate:this.fromDate, toDate:this.toDate, selectedUsers : this.selectedUsers, 
        searchKey:this.searchKey , bookStatus:this.bookStatus, mailingMarket:this.mailingMarket })
    .then(result => {
        //console.log('result:' + result);
        console.log('result.length:' + result.length);
        
        this.magazineSummary = result;
        
        // Find how Many Records allow Book Closing
        for (let i = 0; i < this.magazineSummary.length; i++) {
            if ( this.magazineSummary[i].allowBookClosing ){
                this.userHasBookClosingPerm = true;
                break;
            }
        }

        this.magazineSummary = this.magazineSummary.map(item => {
                                        return {
                                            ...item,
                                            bookIssueClass:
                                                item.bookCloseStatus === 'Closed'
                                                    ? 'slds-truncate closed-bg'
                                                    : 'slds-truncate'
                                        };
                                    });

        console.log('magazineSummary:' + JSON.stringify(this.magazineSummary));

        this.error = undefined;
        this.loaded = true;
    })
    .catch(error => {
        //console.log('error:' + error);
        this.error = error;
        console.log('error:' + JSON.stringify(this.error));
        this.message = JSON.stringify(this.error);
        this.magazineSummary = undefined;
        this.loaded = true;
    });
}   // Read magazine Summary 

//-------------------------Magazine Book Open/Close----------------------------------------------------//
MagazinebookCloseOpen( action){
    this.loaded = false;
     
    magazineBookCloseOpen({ magSum: this.magazineSummary, action: action })
    .then(result => {
        //console.log('result:' + result);
        console.log('MagazinebookCloseOpen result.length:' + result.length);
        
        this.magazineSummary = result;
        
        this.magazineSummary = this.magazineSummary.map(item => {
                                        return {
                                            ...item,
                                            bookIssueClass:
                                                item.bookCloseStatus === 'Closed'
                                                    ? 'slds-truncate closed-bg'
                                                    : 'slds-truncate'
                                        };
                                    });
                                    
        this.userHasBookClosingPerm = false;    // No Checkbox at header after book close/open
        this.magazineBookCloseResultsmode = true; // Show results after book close/open
        console.log('MagazinebookCloseOpen:' + JSON.stringify(this.magazineSummary));

        // Log Book Close/Open Action
        if ( this.logger != undefined ){
            const logData = this.magazineSummary.map(item => ({
                                issueCode: item.issueCode,
                                issueName: item.issueName,
                                jobNTA: item.jobNTA,
                                AlertMessages: item.AlertMessages
                            }));
                            
            this.logger.info('Books' + action + ' Started: ' + JSON.stringify(logData)).addTag(action);
            //this.logger.setField({ SessionId__c: this.sessionId });
            this.logger.setField('Scenario__c', this.sessionId);
            let logId = this.logger.saveLog();
            console.log('Magazine Book ' + action + ' Log Id: ' + logId);

        }
        this.error = undefined;
        this.loaded = true;
    })
    .catch(error => {
        //console.log('error:' + error);
        this.error = error;
        console.log('error:' + JSON.stringify(this.error));
        this.message = JSON.stringify(this.error);
        this.magazineSummary = undefined;
        this.loaded = true;
    });
}   // Read magazine Summary 

//-------------------------Magazine Availability Data ----------------------------------------------------//
readMagazineAvailability(){
    this.loaded = false;

    if ((this.chosenFranchiseId == '') ) this.chosenFranchiseId = undefined;
    
    console.log('FromDate' + this.fromDate);
    console.log('ToDate' + this.toDate);
    getMagazineAvailability({ myOption: this.chosenmyOption, OpRegion: this.chosenOpRegion,
        franId: this.chosenFranchiseId, ProductGroup: this.chosenProductGroup,
        fromDate:this.fromDate, toDate:this.toDate, selectedUsers : this.selectedUsers, searchKey:this.searchKey, coverType:this.coverType })
    .then(result => {
        console.log('result:' + result);
        console.log('result.length:' + result.length);
        
        this.magazineAvailability = result;
        
        console.log('CoverAvailability:' + JSON.stringify(this.magazineAvailability));

        this.error = undefined;
        this.loaded = true;
    })
    .catch(error => {
        //console.log('error:' + error);
        this.error = error;
        console.log('error:' + JSON.stringify(this.error));
        this.message = JSON.stringify(this.error);
        this.magazineAvailability = undefined;
        this.loaded = true;
    });
}   // readMagazineAvailability
//-------------------------Allocation Data ----------------------------------------------------//
readAllocationData(){
    this.loaded = false;

    if ((this.chosenFranchiseId == '') ) this.chosenFranchiseId = undefined;
    
    console.log('FromDate' + this.fromDate);
    console.log('ToDate' + this.toDate);
    getMagazineAllocation({ myOption: this.chosenmyOption, OpRegion: this.chosenOpRegion,
        franId: this.chosenFranchiseId, ProductGroup: this.chosenProductGroup,
        fromDate:this.fromDate, toDate:this.toDate, selectedUsers : this.selectedUsers ,
        Promo:this.chosenPromo, searchKey:this.searchKey, mailingMarket:this.mailingMarket })
    .then(result => {
        //console.log('result:' + result);
        console.log('result.length:' + result.length);
        
        this.magazineAllocation = result;
        
        console.log('Allocation Data:' + JSON.stringify(this.magazineAllocation));
        this.currentAllocationSales = this.magazineAllocation[0]?.AllocatedSales || [];
        this.pendingAllocationSales = this.magazineAllocation[0]?.PendingSales || [];
        this.error = undefined;
        this.loaded = true;
    })
    .catch(error => {
        //console.log('error:' + error);
        this.error = error;
        console.log('error:' + JSON.stringify(this.error));
        this.message = JSON.stringify(this.error);
        this.magazineAllocation = undefined;
        this.loaded = true;
    });
}   // Read Allocation    
//-------------------------Enveloper Summary Data ----------------------------------------------------//
readEnvelopeSummary() {
    this.loaded = false;

    if (this.chosenFranchiseId == '') this.chosenFranchiseId = undefined;

    console.log('FromDate' + this.fromDate);
    console.log('ToDate' + this.toDate);
    getEnvelopeSummary({
        myOption: this.chosenmyOption,
        OpRegion: this.chosenOpRegion,
        franId: this.chosenFranchiseId,
        ProductGroup: this.chosenProductGroup,
        fromDate: this.fromDate,
        toDate: this.toDate,
        selectedUsers: this.selectedUsers,
        searchKey: this.searchKey,
        mailingMarket: this.mailingMarket
    })
        .then(result => {
            console.log('result.length:' + result.length);
            this.envelopeSummary = result;
            console.log('envelopeSummary:' + JSON.stringify(this.envelopeSummary));
            this.error = undefined;
            this.loaded = true;
        })
        .catch(error => {
            this.error = error;
            console.log('error:' + JSON.stringify(this.error));
            this.message = JSON.stringify(this.error);
            this.envelopeSummary = undefined;
            this.loaded = true;
        });
} // Read Envelope Summary 

// Group toggle
groupByJob = false;
handleGroupChange(event) {
    this.groupByJob = event.target.checked;

    this.isLoading = true;
if (this.currentEnvelopeDetails && this.currentEnvelopeDetails.length > 0) {
            setTimeout(() => {
                this.buildTabData();
                this.isLoading = false;
            }, 500);
        } else {
            // No data to process → stop spinner immediately
            this.isLoading = false;
        }
    
    
}

handleBookStatusChange(event) {
        this.bookStatus = event.target.value;
    }

readEnvelopeDetails() {
    this.loaded = false;

    getEnvelopeDetails({
        myOption: this.chosenmyOption,
        franId: this.chosenFranchiseId,
        fromDate: this.fromDate,
        toDate: this.toDate,
        searchKey: this.searchKey,
        mailingMarket: this.mailingMarket
    })
        .then(result => {
            this.envelopeDetails = result.map(item => {
                const quantity = Number(item.quantity) || 1;
                const commission = Number(item.commission) || 0;
                const perUnitCommission = commission / quantity;

                  const predictionScore = (item.predictionScore !== undefined && item.predictionScore !== null)
            ? Number(item.predictionScore).toFixed(2)
            : '';
                return {
                    ...item,
                    commission: Number(perUnitCommission.toFixed(2)),
                    predictionScore: predictionScore
                };
            });

            console.log('After commission result:' + JSON.stringify(this.envelopeDetails));

            this.groupedEnvelopeDetails = {};
            this.tabTooltips = {};
            this.tabKeys = [];
            this.groupedTotals = {};
            this.tabList = [];

            this.envelopeDetails.forEach(item => {
                const key = item.jobNTAName;

                if (!this.groupedEnvelopeDetails[key]) {
                    this.groupedEnvelopeDetails[key] = [];

                    const mailDate = item.mailDateFormatted || 'N/A';
                    const cleanedKey = item.jobName;
                    const market = item.jobMarket;
                    const tooltip = `Job: ${cleanedKey}\nMarket: ${market}\nMail Date: ${mailDate}`;

                    this.tabList.push({ label: key, value: key, tooltip });

                    this.groupedTotals[key] = {
                        totalAmount: 0,
                        totalQuantity: 0,
                        totalCommission: 0,
                        job: '',
                        market: '',
                        mailDate: ''
                    };
                }

                this.groupedEnvelopeDetails[key].push(item);
                this.groupedTotals[key].totalAmount += item.amount || 0;
                this.groupedTotals[key].totalQuantity = (this.groupedTotals[key].totalQuantity || 0) + 1;
                this.groupedTotals[key].totalCommission += item.commission || 0;
                this.groupedTotals[key].job = item.jobName;

                if (!this.groupedTotals[key].market) {
                    let market = item.jobMarket || '';
                    this.groupedTotals[key].market = market;
                }
                if (!this.groupedTotals[key].mailDate) {
                    this.groupedTotals[key].mailDate = item.mailDateFormatted || '';
                }
            });

            this.currentTab = this.tabList[0]?.value;
            this.currentEnvelopeDetails = this.groupedEnvelopeDetails[this.currentTab];
            this.buildTabData();
            this.loaded = true;
        })
        .catch(error => {
            this.error = error;
            this.message = JSON.stringify(error);
            this.loaded = true;
        });
}

buildTabData() {
    this.groupedEnvelopeDetails = {};
    this.groupedTotals = {};
    this.tabList = [];

    this.envelopeDetails.forEach(item => {
        // -------- key: job vs jobNTA --------
        const key = this.groupByJob ? item.jobName : item.jobNTAName;

        // Initialize grouping
        if (!this.groupedEnvelopeDetails[key]) {
            this.groupedEnvelopeDetails[key] = [];
            this.groupedEnvelopeDetails[key]._seenOrderProducts = new Set();

            const mailDate = item.mailDateFormatted || 'N/A';
            const market = item.jobMarket;
            const tooltip = `Job: ${item.jobName}\nMarket: ${market}\nMail Date: ${mailDate}`;

            // Tab label is always clean (no -id)
            const label = this.groupByJob ? item.jobName : item.jobNTAName;
            this.tabList.push({ label, value: key, tooltip });

            this.groupedTotals[key] = {
                totalAmount: 0,
                totalQuantity: 0,
                totalCommission: 0,
                job: item.jobName,
                market,
                mailDate
            };
        }

        // -------- Deduplication when grouping by Job --------
        const seen = this.groupedEnvelopeDetails[key]._seenOrderProducts;
        if (!this.groupByJob || !seen.has(item.orderProductSummaryId)) {
            if (this.groupByJob) seen.add(item.orderProductSummaryId);

            this.groupedEnvelopeDetails[key].push(item);
            this.groupedTotals[key].totalAmount += item.amount || 0;
            this.groupedTotals[key].totalQuantity += 1;
            this.groupedTotals[key].totalCommission += item.commission || 0;
        }
    });

    // Remove helper sets
    Object.keys(this.groupedEnvelopeDetails).forEach(k => {
        delete this.groupedEnvelopeDetails[k]._seenOrderProducts;
    });

    this.currentTab = this.tabList[0]?.value;
    this.currentEnvelopeDetails = this.groupedEnvelopeDetails[this.currentTab];
}

get totalSales() {
    const currentTotals = this.groupedTotals[this.currentTab];
    const total = currentTotals?.totalAmount ?? 0;
    return total.toFixed(2);
}
get totalQuantity() {
    const currentTotals = this.groupedTotals[this.currentTab];
    return currentTotals?.totalQuantity ?? 0;
}
get totalCommission() {
    const currentTotals = this.groupedTotals[this.currentTab];
    const total = currentTotals?.totalCommission ?? 0;
    return total.toFixed(2);
}
get jobNTAName() {
    const currentTotals = this.groupedTotals[this.currentTab];
    return currentTotals?.job ?? '';
}
get marketName() {
    const currentTotals = this.groupedTotals[this.currentTab];
    return currentTotals?.market ?? '';
}
get mailDate() {
    const currentTotals = this.groupedTotals[this.currentTab];
    return currentTotals?.mailDate ?? '';
}
get piecesLabel() {
    return this.groupByJob ? 'Pieces per Job' : 'Pieces per NTA';
}

// Read Envelope Details 
//------------------------------------------------------------------------------//
    handleShowCompletedChange(event){
           // console.log('handleShowCompletedChange:' + JSON.stringify(event.detail));
             console.log('AdRequestStatus:' + JSON.stringify(event.detail));
            this.adRequestStatus = event.target.value;
            console.log('AdRequestStatus:' + this.adRequestStatus);
        }
    //handleCopyButtonClick(event){
   //     console.log('Copy to Clipboard Event:' + this.openSections);
   // }

    handleToDateChange(event){
        console.log('handletodatechange:' + JSON.stringify(event.detail));
        this.toDate = event.detail.value;
        
    }

    handleFromDateChange(event){
        console.log('handleFromDateChange:' + JSON.stringify(event.detail));
        this.fromDate = event.detail.value;
        this.toDate = this.addDays(this.fromDate,5);
        

        // remove error message -CP 7/10
        const toDateInput = this.template.querySelector('[data-id="toDate"]');
        if (toDateInput) {
            toDateInput.value = this.toDate;           
            toDateInput.setCustomValidity('');          
            toDateInput.reportValidity();               
        }
    }
    handleSearch(event) {
        this.searchKey = event.target.value.toLowerCase();

    }
    addDays(stDate, days){
        let result = new Date(stDate);
        result.setDate(result.getDate() + days);
        return result.toISOString();
        //var someDate = new Date(new stDate.getTime()+(days *24*60*60*1000)); //added x days to todays date
       // return someDate.toISOString();
    }
    getDate(days){
        var someDate = new Date(new Date().getTime()+(days *24*60*60*1000)); //added x days to todays date
        return someDate.toISOString();
    }
    onColumClickAct(event){
        console.log('Contracted Sort:' + event.currentTarget.dataset.key);
        this.loaded = false;
        this.sortDirection = this.sortDirection === 'asc' ? 'desc': 'asc';
        let parseData = JSON.parse(JSON.stringify(this.contractedSales));
        this.contractedSales = this.sortData(event.currentTarget.dataset.key,this.sortDirection,  parseData);

        this.loaded = true;

    }
    onColumClickQt(event){
        console.log('QT Sort:' + event.currentTarget.dataset.key);
        this.loaded = false;
        this.sortDirection = this.sortDirection === 'asc' ? 'desc': 'asc';
        let parseData = JSON.parse(JSON.stringify(this.inProgressSales));
        this.inProgressSales = this.sortData(event.currentTarget.dataset.key,this.sortDirection,  parseData);

        this.loaded = true;

    }
    onColumClickAdReq(event){
        console.log('Ad Req Sort:' + event.currentTarget.dataset.key);
        this.loaded = false;
        this.sortDirection = this.sortDirection === 'asc' ? 'desc': 'asc';
        let parseData = JSON.parse(JSON.stringify(this.adRequests));
        this.adRequests = this.sortData(event.currentTarget.dataset.key,this.sortDirection,  parseData);

        this.loaded = true;

    }
    onColumClickMailing(event){
        console.log('Mailing Sort:' + event.currentTarget.dataset.key);
        this.loaded = false;
        this.sortDirection = this.sortDirection === 'asc' ? 'desc': 'asc';
        let parseData = JSON.parse(JSON.stringify(this.mailingSales));
        this.mailingSales = this.sortData(event.currentTarget.dataset.key,this.sortDirection,  parseData);

        this.loaded = true;

    }
    onColumClickMagazine(event){
        console.log('Magazine Sort:' + event.currentTarget.dataset.key);
        this.loaded = false;
        this.sortDirection = this.sortDirection === 'asc' ? 'desc': 'asc';
        let parseData = JSON.parse(JSON.stringify(this.magazineSummary));
        this.magazineSummary = this.sortData(event.currentTarget.dataset.key,this.sortDirection,  parseData);

        this.loaded = true;

    }
       onColumClickInventory(event){
        console.log('Inventory Sort:' + event.currentTarget.dataset.key);
        this.loaded = false;
        this.sortDirection = this.sortDirection === 'asc' ? 'desc': 'asc';
        let parseData = JSON.parse(JSON.stringify(this.magazineAvailability));
        this.magazineAvailability = this.sortData(event.currentTarget.dataset.key,this.sortDirection,  parseData);

        this.loaded = true;

    }
    onColumClickAllocation(event){
        console.log('Allocation Sort:' + event.currentTarget.dataset.key);
        this.loaded = false;
        this.sortDirection = this.sortDirection === 'asc' ? 'desc': 'asc';
        let parseData = JSON.parse(JSON.stringify(this.magazineAllocation));
        this.magazineAllocation = this.sortData(event.currentTarget.dataset.key,this.sortDirection,  parseData);

        this.loaded = true;

    }
    onColumClickEnvelopSum(event){
        console.log('Envelope Sum Sort:' + event.currentTarget.dataset.key);
        this.loaded = false;
        this.sortDirection = this.sortDirection === 'asc' ? 'desc': 'asc';
        let parseData = JSON.parse(JSON.stringify(this.envelopeSummary));
        this.envelopeSummary = this.sortData(event.currentTarget.dataset.key,this.sortDirection,  parseData);

        this.loaded = true;

    }

    sortData(fieldname, direction, parseData) {
        // serialize the data before calling sort function
        //let parseData = JSON.parse(JSON.stringify(this.compDetails));

        // Return the value stored in the field
        let keyValue = (a) => {
            var curr = a;
            var retValue;
            var result = fieldname.split('.');
            result.forEach(function(val,index,array){
                retValue = curr[val];
                curr = retValue;
            });

            return retValue;
        };

        // cheking reverse direction
        let isReverse = direction === 'asc' ? 1: -1;

        // sorting data
        parseData.sort((x, y) => {
            x = keyValue(x) ? keyValue(x) : ''; // handling null values
            y = keyValue(y) ? keyValue(y) : '';

            // sorting values based on direction
            return isReverse * ((x > y) - (y > x));
        });

        // set the sorted data to data table data
        //this.compDetails = parseData;
        return parseData;

    }
    handleCopyButtonClick(event){
        console.log('Copy to Clipboard Event:' + this.chosenViewType);
        
        let flds;
        let fldHeadings;
        let data;
        let fileName;

        if ( this.chosenViewType == undefined)    return;

        this.loaded = false;
        if (this.chosenViewType == 'AdRequest'){

            flds = ['AccountName','ClientExtId','StartDate',
                'CaseNumber','Status','eRepeated','ProductCode','VersionName',
                'extGgraphicId','earliestDeadlineTime','graphicDeadlineTime',
                'quoteName','quoteStatus',
                'AccountOwnerName', 'Franchise', 'vpoordName', 'BundleName'];
    
            fldHeadings = ['Account','Ext Id','Start Date',
                'Case Number','Sts','eRepeated','Product','Version Name',
                'Graphic#','Order/Copy Deadline','Art Approval Deadline',
                'Quote', 'Qt Status',
                'Acct Owner','Market','VPO Order','Bundle Name'];

                data = this.adRequests;
                fileName = 'AdRequest';
        }

        if (this.chosenViewType == 'Quote'){
            flds = ['AccountName','ClientExtId','StartDate',
                'quoteName','quoteStatus','ProductCode',
                'earliestDeadlineTime','graphicDeadlineTime',
                'Quantity','TotalPrice','cpm',
                'Discount_Promotion','AccountOwnerName', 'Franchise','BundleName'];
    
                fldHeadings = ['Account','Ext Id','Start Date',
                'Quote','Quote Status','Product',
                'Order/Copy Deadline','Art Approval Deadline',
                'Qty','Amount','CPM',
                'Promotion','Acct Owner','Market','Bundle Name'];

                data = this.inProgressSales;
                fileName = 'Quote';
        }
        if (this.chosenViewType == 'Contract'){

            flds = ['AccountName','ClientExtId','StartDate',
            'ContractNumber','ProductCode',
            'earliestDeadlineTime','graphicDeadlineTime',
            'Quantity','TotalPrice','cpm',
            'Discount_Promotion','ContractOwnerName', 'Franchise','firstAdReq.CaseNumber','firstAdReq.Status','BundleName'];

            fldHeadings = ['Account','Ext Id','Start Date',
            'Contract','Product',
            'Order/Copy Deadline','Art Approval Deadline',
            'Qty','Amount','CPM',
            'Promotion','Sales Rep','Market','AdReq','AdReq Status',  'Bundle Name'];

                data = this.contractedSales;
                fileName = 'Contract';
        }
        
        if (this.chosenViewType == 'Mailing'){
            

            flds = ['issueName','Mailer','MailDate','jobNTA','dvShortName',
                'ProductCode','projecetdQty','Discount_Promotion',
                'AccountName','ClientExtId','ContractNumber',
                'ContractOwnerName','CaseNumber','Status','extGgraphicId', 'Franchise'];

            fldHeadings =  ['Book/Issue','Mailer','Mail Date','job NTA','Version',
                'Product Code','Mail Qty','Promo',
                'Account Name','Client ExtId','ContractNumber',
                'Acct Owner','Case Number','Status','Graphic#', 'Selling Market'];

                data = this.mailingSales;
                fileName = 'Mailing';
        }
        if (this.chosenViewType == 'Magazine'){


            flds = ['issueName','Mailer','MailDate','TotalPrice','jobNTA','projecetdQty', 
                'localSoldpages', 'nsSoldpages',
                  'needpages','soldpages',
                'Count_Front', 'Count_Back','Count_Full','Count_Half','Count_2P','Count_Third',
                'Unq_Count_CCO',
                'Unq_Count_Insert','Unq_Count_PostCard', 'Unq_Count_CSI'];

            fldHeadings =  ['Book/Issue','Market','Mail Date','Booked Revenue','job NTA','Mail Qty',
                'Loc Sold Pgs', 'Oth Sold Pgs', 
                 'Need Pages', 'Total Sold Pages',
                'Front', 'Back', 'Full','Half','2Pgs','1/3 Pg',
                'CCO',
                'Insert','Post Card','CSI'];

            data = this.magazineSummary;
            fileName = 'Magazine';
        }

            if (this.chosenViewType == 'CoverAvailability'){


            flds = ['issueName','Mailer','MailDate','jobNTA','projecetdQty', 
                'frontCover', 'backCover', 'coverWrapCard'];

            fldHeadings =  ['Book Name','Market','Mail Date','Job NTA','Mail Qty','Front Cover',
                'Back Cover', 'Cover Wrap'];
                data = this.magazineAvailability;
                fileName = 'Inventory Availability';

           
        }
        if (this.chosenViewType == 'EnvelopeDetails'){ //CP7/8


            flds = ['accountName','externalId','predictionScore','startDateFormatted',
                'contractNumber','productCode','promotion','quantity','amount','perNTAAmount','commission','versionName','bundleName','salesRep'

            ];

            fldHeadings =  ['Account','Ext Id','Churn%','Start Date',
                'Contract','Product','Promotion','#NTAs','Ord Amt','Per NTA$','Commission','Version Name','Bundle Name','Sales Rep'

            ];

            data = this.currentEnvelopeDetails;
            fileName = 'EnvelopeDetails';
        }
        if (this.chosenViewType == 'Allocation'){
            

            flds = ['Account','ClientExtId','ContractNumber'
                ,'ContractOwnerName','productType','ProductName','Quantity' 
                ,'Discount_Promotion','TotalPrice','TotalOrderPrice','TotalBalanceDue','CaseNumber','Status','graphicLinks','Franchise','OrderAt'
                  ];

            fldHeadings =  ['Account',
                'Ext Id','Contract','Acct Owner',
                'Product Type','Product','Mail Qty',
                'Promo','Ad $', 'Order $','Balance $','Ad Req','Ad Req Status', 'Graphic#','Selling Market','Order At'];
              let copycurrentallocatedSales=[];
              copycurrentallocatedSales=
              this.currentAllocationSales.map((row) => ({
                ...row, // Keep all original columns
                Account:row.AccountName,
                ContractNumber:row.ContractNumber,
                CaseNumber:row.CaseNumber,
                               
            }));
            data = copycurrentallocatedSales; 
            fileName = 'Allocation';
        }
        
        if (this.chosenViewType == 'EnvelopeSummary'){


            flds = ['ZVP_NTA_Desc__c','ZVP_Job__r.ZVP_Job_Franchise_Display_Name__c','ZVP_Job__r.ZVP_MailDate__c','Name','ZVP_NTA_Qty__c', 
                'ZVP_Envelope_Count_Coupon__c', 'ZVP_Envelope_Count_2F__c', 'ZVP_Envelope_Count_PlusOne__c',
                'ZVP_Envelope_Count_Oversize__c', 'ZVP_Envelope_Count_3F__c','ZVP_Envelope_Count_6F__c','ZVP_Envelope_Count_SI__c','ZVP_Envelope_Count_CpnCard__c','ZVP_Envelope_Count_Circular__c','ZVP_Envelope_Count_Other__c',
                'ZVP_Envelope_Total_Pcs__c','ZVP_Envelope_Total_Panels__c',
                'ZVP_Envelope_Count_OnPak__c'];

            fldHeadings =  ['NTA Desc','Maket','Mail Date','job NTA','Mail Qty',
                'Coupon', '2P Fly', 'PlusOne', 
                'OverSize', '3P Fly', '6P Fly','SI','Card','Circular','Other',
                'Tot Pcs', 'Tot Panels',
                'OnPak'];
                data = this.envelopeSummary;
                fileName = 'EnvelopeSummary';
        }
        this.copyOrDownload(data, flds, fldHeadings, fileName);
        this.loaded = true;  
    }

    copyOrDownload(vdata, vflds, vfldHeadings, fileName) {
    if (!vdata || vdata.length === 0) return;

    if (vdata.length <= 5000) {
        this.copyToClipBoard(vdata, vflds, vfldHeadings);
    } else {
        this.downloadAsExcel(vdata, vflds, vfldHeadings, fileName);
    }
}

    copyToClipBoard(vdata, vflds, vfldHeadings){
        console.log('vdata: ' + vdata);
        if ( vdata == '') return;
        /*
        console.log('Copy to Clipboard vdata: ' + JSON.stringify(vdata));

		const flatten = (obj, roots = [], sep = '.') => Object
		// find props of given object
			.keys(obj)
			// return an object by iterating props
			.reduce((memo, prop) => Object.assign(
				// create a new object
				{},
				// include previously returned object
				memo,
				Object.prototype.toString.call(obj[prop]) === '[object Object]'
					// keep working if value is an object
					? flatten(obj[prop], roots.concat([prop]))
					// include current prop and value and prefix prop with the roots
					: {[roots.concat([prop]).join(sep)]: obj[prop]}
			), {})


		var flatdata = vdata.map(function (row) {
			return flatten(row)
		})
		console.log('Copy to Clipboard flatdata: ' + JSON.stringify(flatdata));

        */
            console.log('Copy to Clipboard vdata: ' + JSON.stringify(vdata));

        const flatten = (obj, roots = [], sep = '.') =>
            Object.keys(obj).reduce((memo, prop) => Object.assign(
                {},
                memo,
                Object.prototype.toString.call(obj[prop]) === '[object Object]'
                    ? flatten(obj[prop], roots.concat([prop]), sep)
                    : { [roots.concat([prop]).join(sep)]: obj[prop] }
            ), {});

        function isDateTime(value) {
            // Try parsing and check if it's a valid date-time string
            const date = new Date(value);
            return !isNaN(date) && typeof value === 'string' && value.match(/T\d{2}:\d{2}:\d{2}/);
        }

        function convertDateTimeFieldsToLocal(flatRow) {
            const newRow = {};
            for (const key in flatRow) {
                const value = flatRow[key];
                if (isDateTime(value)) {
                    const localDate = new Date(value).toLocaleString(); // Customize with locale or options if needed
                    newRow[key] = localDate;
                } else {
                    newRow[key] = value;
                }
            }
            return newRow;
        }

        const flatdata = vdata.map(row => {
            const flatRow = flatten(row);
            return convertDateTimeFieldsToLocal(flatRow);
        });

        console.log('Copy to Clipboard flatdata: ' + JSON.stringify(flatdata));


		const el = document.createElement('textarea');
		var jsondata = flatdata;
        var fields = Object.keys(jsondata[0])
        if (vflds) fields = vflds;        // Use Required Fields
		var replacer = function (key, value) {
			return value === null ? '' : value
		}
		var csv = jsondata.map(function (row) {
			return fields.map(function (fieldName) {
				return JSON.stringify((row[fieldName]), replacer)
			}).join('\t')
		})
		//csv = csv.split('"').join('');
        if ( vfldHeadings)
            csv.unshift(vfldHeadings.join('\t')) // add header column
        else
            csv.unshift(fields.join('\t'))

		csv = csv.join('\r\n');
		console.log(csv);
		el.value = csv;
		document.body.appendChild(el);
		el.select();
		document.execCommand('copy');
		document.body.removeChild(el);   
    }

    
  downloadAsExcel(vdata, vflds, vfldHeadings, fileName) {
    try {
        let csv = '';

        // Header
        csv += (vfldHeadings || vflds).join(',') + '\n';

        // Rows
        vdata.forEach(row => {
            const values = vflds.map(field => {
                let val = row[field];
                if (val === null || val === undefined) {
                    val = '';
                }
                return `"${String(val).replace(/"/g, '""')}"`;
            });
            csv += values.join(',') + '\n';
        });

    
        const encodedUri = 'data:text/csv;charset=utf-8;base64,' +
            btoa(unescape(encodeURIComponent(csv)));

        const link = document.createElement('a');
        link.setAttribute('href', encodedUri);
        link.setAttribute('download', `${fileName}.csv`);
        link.style.display = 'none';

        document.body.appendChild(link);
        link.click();
        document.body.removeChild(link);

    } catch (e) {
        console.error('CSV download failed', e);
    }
}
    updateadRequestHandler(event){
        this.visibleadRequests=[...event.detail.records]
        console.log(event.detail.records)
    }
    updateinProgressSalesHandler(event){
        this.visibleinProgressSales=[...event.detail.records]
        console.log(event.detail.records)
    }
    updatecontractedSalesHandler(event){
        this.visiblecontractedSales=[...event.detail.records]
        console.log(event.detail.records)
    }
    updatemailingSalesHandler(event){
        this.visiblemailingSales=[...event.detail.records]
        console.log(event.detail.records)
    }
    updatemagazineSummaryHandler(event){
        this.visiblemagazineSummary=[...event.detail.records]
        console.log(event.detail.records)
    }
    updatemagazineAllocationHandler(event){
        this.visiblemagazineAllocation=[...event.detail.records]
        console.log(event.detail.records)
    }
    
     updateenvelopeSummaryHandler(event){
        this.visibleenvelopeSummary=[...event.detail.records]
        console.log(event.detail.records)
    }

    updatemagazineAvailabilityHandler(event){
        this.visiblemagazineAvailability=[...event.detail.records]
        console.log(event.detail.records)
    }

    @wire(getUsers, {})
    wiredUserOptions({ error, data }) {
        if (data) {
            try {
                //this.l_Users = data; 
                let options = [];
                    
                for (var key in data) {
                    options.push({ label: data[key].Name, value: data[key].Name  });
                }
                this.UserOptions = options;

            } catch (error) {
                console.error('getUser error here', error);
            }
        } else if (error) {
            console.error('getUser error here', error);
        }
    }
    handleUserChange(event) {
        console.log('Users: '+ JSON.stringify(event.detail.payload.values));
        this.selectedUsers = event.detail.payload.values;
        
    }
    get showopRegion(){
        return this.chosenViewType == 'Quote' || this.chosenViewType == 'Contract' 
                    || this.chosenViewType == 'AdRequest';
    }
    get showSellingMarket(){
        return this.chosenViewType == 'Quote' || this.chosenViewType == 'Contract' 
                    || this.chosenViewType == 'AdRequest'|| this.chosenViewType == 'Mailing' ;
    }
    get showprodGroup(){
        return this.chosenViewType == 'Quote' || this.chosenViewType == 'Contract' 
                    || this.chosenViewType == 'AdRequest' || this.chosenViewType == 'Mailing'  ; 
    }
    get showpromo(){
        return this.chosenViewType == 'Quote' || this.chosenViewType == 'Contract' 
                    || this.chosenViewType == 'Mailing';
    }
    

    get showshowCompleted(){
        return  this.chosenViewType == 'AdRequest' ;
    }
    get showuser(){
        return this.chosenViewType == 'Quote' || this.chosenViewType == 'Contract' 
                    || this.chosenViewType == 'AdRequest' || this.chosenViewType == 'Mailing';
    }
    get showSearch(){
        if ( this.chosenViewType == 'Mailing' || this.chosenViewType == 'Magazine' || this.chosenViewType == 'Allocation' || this.chosenViewType == 'CoverAvailability'){
        this.searchTitle = 'Mailing Market, JobNTA/Issue , Book ';
        }
        else if ( this.chosenViewType == 'EnvelopeSummary' ){
            this.searchTitle = 'Mailing Market, JobNTA , NTA Desc';
        }
        else if ( this.chosenViewType == 'EnvelopeDetails'){
            this.searchTitle = 'Mailing Market, JobNTA';
        }
        else {
            this.searchTitle = 'Client Name/ExtId/Legacy Id/Clipp Business Id';
        }
        return this.chosenViewType == 'Quote' || this.chosenViewType == 'Contract' 
                    || this.chosenViewType == 'AdRequest' || this.chosenViewType == 'Mailing' 
                    || this.chosenViewType == 'Magazine' 
                    || this.chosenViewType == 'Allocation' 
                    || this.chosenViewType == 'EnvelopeSummary'
                    || this.chosenViewType == 'EnvelopeDetails'//CP
                    || this.chosenViewType == 'CoverAvailability';//CP
                    
    }
    get showFromDate(){
        if ( this.chosenViewType == 'Mailing' || this.chosenViewType == 'Magazine' || this.chosenViewType == 'Allocation' ||
                this.chosenViewType == 'EnvelopeSummary' || this.chosenViewType == 'EnvelopeDetails' || this.chosenViewType == 'CoverAvailability' )
        {
            this.FromLabel = 'Maildate From';
        }
        else if ( this.chosenViewType == 'Quote' ){
            this.FromLabel = 'Bundles Start From';
        }
        else if ( this.chosenViewType == 'Contract' ){
            this.FromLabel = 'Bundles Start From';
        }
        else if ( this.chosenViewType == 'AdRequest' ){
            this.FromLabel = 'Art Deadline From';
        }
        else {
            this.FromLabel = 'From';
        }
        return true ;
    }
    get showmyOption(){
        return this.chosenViewType == 'Quote' || this.chosenViewType == 'Contract' 
                    || this.chosenViewType == 'AdRequest' || this.chosenViewType == 'Mailing'
                    || this.chosenViewType == 'Allocation'
                    || this.chosenViewType == 'EnvelopeDetails';
    }

     get showCoverAvilability(){
        return this.chosenViewType == 'CoverAvailability';
    }
    
    get showbookStatus(){
        return this.chosenViewType == 'Magazine' ;
    } 
    get showMailingMarket() {
        return this.chosenViewType === 'Mailing'
        || this.chosenViewType === 'Magazine'
        || this.chosenViewType === 'Allocation'
        || this.chosenViewType === 'EnvelopeSummary'
        || this.chosenViewType === 'EnvelopeDetails';
    }

    handleMailingMarketChange(event) {
        this.mailingMarket = event.target.value;
    }
    
    handleBookTabActive(event) {
        this.loaded = false;
        const selectedTabValue = event.target.value;
        const selectedTab = this.magazineAllocation.find(tab => tab.key === selectedTabValue);
        console.log("Selected Tab:"+selectedTabValue +" Contains Key"+selectedTab);
        this.currentAllocationSales = selectedTab ? selectedTab.AllocatedSales : [];
        this.pendingAllocationSales = selectedTab ? selectedTab.PendingSales : [];
        this.isPendingSaleExist = this.pendingAllocationSales == ''? false:true;
        this.loaded = true;

    }
 handleEnvelopeTabActive(event) {
        this.loaded = false;
        const selectedTabValue = event.target.value;
        this.currentTab = selectedTabValue;
        this.currentEnvelopeDetails = this.groupedEnvelopeDetails[selectedTabValue] || [];
        this.loaded = true;

    }
    
    get userHasBookclosingPermission() {
        return hasBookclosingPermission;
    }

    get alwaysTrue()
    {
        return true;
    }
}   // Lwc End