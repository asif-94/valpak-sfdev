import { LightningElement, api, track, wire } from 'lwc';
import getDefaults from '@salesforce/apex/SimpleQuoteController.getDefaults';
import getMailingJobs from '@salesforce/apex/SimpleQuoteController.getMailingJobs';
import createQuoteBundle from '@salesforce/apex/SimpleQuoteController.createQuoteBundle';
import addDistribution from '@salesforce/apex/SimpleQuoteController.addDistribution';
import { NavigationMixin } from 'lightning/navigation';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';


export default class Lwc_SimpleQuote extends NavigationMixin(LightningElement) {

    @api recordId;
    @api objectApiName;
    @api flexipageRegionWidth;
    @track isLoading = true;
    @track selectedProductGroup;
    @track selectedProduct;
    @track CCOAllowed = false;
    @track selectedProductName;
    @track versionName = 'V1';
    @track marketOptions = [];
    @track selectedMailingMarket;
    @track counter = 0; 
    @track selectedJob;
    @track selectedJobNTAs;
    @track selectedDistribution = [];
    @track jobselectedrows = [];    // Pre Selected Jobs
    @track ntaselectedrows = [] ; //Pre Selected NTAs
    //@track maxNTASelection = 9999;
    @track pageNumber = 1;
    @track data = {};
    @track mailingJobs = {};
    @track zipntaMap = [];
    @track CCODealPrice ;
    @track CCODealValue;
    @track error;
    @track message;
    @track jobdata;
    @track jobNTAdata;
    @track frequency = 1;
    @track quoteRecord;
    @track startDateTime;
    @track frequecydisable = false;
    @track jobsMap = new Map();
    @track minCycle;
    @track maxCycle;
    @track totalDistQty = 0;
    @track nta_searchkey;
    @track zipFranNTAs='';
    @track jobNtaEntry='';
    @track bundleNumber=0;
    @track isAddBundleDisabled = true;
    @track versionAllowed = false;

    jobcolumns = [
        {
            label: 'Mail Date',
            fieldName: 'ZVP_MailDate__c',
            type: 'date-local',
            typeAttributes: { month: '2-digit', day: '2-digit' },
            initialWidth: 100 // Fixed width for date column
        },
        { 
            label: 'Job', 
            fieldName: 'Name', 
            type: 'text', 
            initialWidth: 70 // Adjust width for Job Name
        },
        { 
            label: 'Brand', 
            fieldName: 'ZVP_Brand__c', 
            type: 'text', 
            initialWidth: 150 // Adjust width for Brand Name
        }
    ];
    
    
    jobNTAcolumns = [
        { label: 'NTA Name', fieldName: 'ZVP_NTA_Desc__c', type: 'text', initialWidth: 160 },
        { label: 'JobNTA', fieldName: 'Name', type: 'text', initialWidth: 85 },
        { label: 'Issue', fieldName: 'ZVP_Job_NTA_Info_Display__c', type: 'text', initialWidth: 125 },
        { label: 'Quantity', fieldName: 'ZVP_NTA_Qty__c', type: 'number', initialWidth: 70 },
    ];
/*
    connectedCallback() {
        const key = 'addBundleUnlockTime';
        const now = Date.now();
        const unlockTime = sessionStorage.getItem(key);

        if (!unlockTime || now >= parseInt(unlockTime, 10)) {
            // No previous unlock time or it's in the past
            this.isAddBundleDisabled = true;
            const newUnlockTime = now + 30000; // 30 seconds
            sessionStorage.setItem(key, newUnlockTime);

            setTimeout(() => {
                this.isAddBundleDisabled = false;
            }, 30000);
        } else {
            // Still within wait period
            const remainingTime = parseInt(unlockTime, 10) - now;

            this.isAddBundleDisabled = true;

            setTimeout(() => {
                this.isAddBundleDisabled = false;
            }, remainingTime);
        }
    }

*/
    connectedCallback() {
        debugger;
        console.log('connectedCallback isAddBundleDisabled:' + this.isAddBundleDisabled);
        // Enable button after 30 seconds
        setTimeout(() => {
            this.isAddBundleDisabled = false;
        }, 30000); // 30 seconds
    }
 
    constructor(){
        super();
        
        const now = new Date();
        const isoString = now.toISOString();
       
        console.log('isoString:' + isoString);
        this.startDateTime = isoString;
        console.log('startDateTime:' + this.startDateTime);

        this.isLoading  = true;
    }
    
    @wire(getDefaults, { recordId: '$recordId' })
        getDefaultsWire({ error, data }) {
            console.log('data:' + data);
            console.log('error:' + error);
            
            if (data) {
                this.data = data;
                this.error = undefined;
                //this.startDateTime = data.startDateTime;
                //console.log('startDateTime:' + this.startDateTime);
                this.isLoading  = false;
            } else if (error) {
                this.isLoading  = false;
                if (Array.isArray(error.body)) {
                    this.message = error.body.map(e => e.message).join(', ');
                } else if (typeof error.body.message === 'string') {
                    this.message = error.body.message;
                }
                /*
                this.dispatchEvent(
                    new ShowToastEvent({
                        title: 'Error loading Products',
                        message: this.message,
                        variant: 'error',
                    }),
                );
                */
                this.isLoading  = false; 
            }
            }
    
    handleMailingArea(event) {
        //this.selectedMailingMarket = event.detail.value;
        this.isLoading  = true;
        console.log('selectedProduct:' + this.selectedProduct);
        this.versionName = 'V1';    // Reset Version Name 
        const allValid = [
            ...this.template.querySelectorAll('lightning-input'),
        ].reduce((validSoFar, inputCmp) => {
            inputCmp.reportValidity();
            return validSoFar && inputCmp.checkValidity();
        }, true);
        if (allValid) {
            
            if ( this.selectedProductGroup === 'I will Choose Later') {
                //this.pageNumber = 3;
                // console.log('pageNumber:' + this.pageNumber);
                this.createQuoteBundle();       // Call To Create Quote Header SYNC
               // this.callSaveDistribution();     // Call to Get Quote and Display on 3rd Page
            }
            else if ( this.selectedProduct != undefined){
                this.pageNumber = 2;
                console.log('pageNumber:' + this.pageNumber);
                this.bundleNumber++;
                this.readMailingJobs()
            }
            else {
                 //alert('Select Product and Enter Frequency.');
                 alert('Please select a product.');
            }
        } else {
             //alert('Select Product and Enter Frequency');
             alert('Please select a product.');

        }


    }


    handleProductChange(event) {
        console.log('handleProductChange:' + event.target.value);
        this.selectedProduct = event.target.value;

        const selectedOption = this.ProductOptions.find(opt => opt.value === this.selectedProduct);
        this.selectedProductName = selectedOption ? selectedOption.label : '';
    
        

        // Find CCO Allowed
        this.CCOAllowed = false;
        this.versionAllowed = false;
        for (var i = 0;i < this.data.products.length;i++) {

            if ( this.data.products[i].Id == this.selectedProduct 
                && this.data.products[i].SBQQ__OptionalSKU__r.ZVP_Promos_Allowed__c != undefined 
                && this.data.products[i].SBQQ__OptionalSKU__r.ZVP_Promos_Allowed__c.includes('CCO') ) {
                this.CCOAllowed = true;
            }
            if ( this.data.products[i].Id == this.selectedProduct 
                && ( this.data.products[i].SBQQ__OptionalSKU__r.ZVP_Versioning__c == true || 
                        this.data.products[i].SBQQ__ConfiguredSKU__r.ZVP_Versioning__c ==  true  ) ) {
                    this.versionAllowed = true;
                }
            
        }
        console.log('selectedProductName:' + this.selectedProductName);

    }

    handleproductGroupChange(event) {
        console.log('handleproductGroupChange:' + event.target.value);
        
        this.selectedProductGroup = event.target.value;
        this.CCOAllowed = false;
        if ( this.selectedProductGroup === 'I will Choose Later'){
            this.frequency = 1;
        }
        this.readProducts(this.selectedProductGroup);
        }

    readProducts(grpName){
        let lstOption = [];
            for (var i = 0;i < this.data.products.length;i++) {
                let prodgrp = this.data.products[i].SBQQ__OptionalSKU__r.ZVP_Product_Group2__c;
                if ( ! prodgrp.includes('Valpak')){ 
                if ( this.data.products[i].SBQQ__Feature__r != undefined){
                    prodgrp += '-' + this.data.products[i].SBQQ__Feature__r.Name;
                }
                else {
                    prodgrp += '-Other';
                }
                }
                                
                if ( prodgrp != grpName || grpName == 'I will Choose Later') continue;
                if ( this.data.products[i].SBQQ__ConfiguredSKU__r.Name.includes('Digital'))
                    lstOption.push({value: this.data.products[i].Id, label: this.data.products[i].SBQQ__OptionalSKU__r.Name + ' w/Digital' + ' [' + this.data.products[i].SBQQ__OptionalSKU__r.ProductCode + ']' });
                else
                    lstOption.push({value: this.data.products[i].Id, label: this.data.products[i].SBQQ__OptionalSKU__r.Name + ' [' + this.data.products[i].SBQQ__OptionalSKU__r.ProductCode + ']' });


            }
            this.ProductOptions = lstOption;


        }

    get isversionsDisabled(){
        return !this.versionAllowed;        // Disable when Version NOT Allowed 
    }
    get combinedTitle2() {
            return `Quick Quote 2.0 - ${this.selectedProductName}`;
        }

    get isProductPage(){
        return this.pageNumber === 1;
    }
    get isMailingPage(){

        return this.pageNumber === 2;
    }
    get isQuotePage(){
        return this.pageNumber === 3;
    }
    get isfrequencyFound(){
        return this.frequency != undefined;
    }
    get showfrequency(){
        return this.selectedProductGroup != 'I will Choose Later';
    }

    get productGroupOptions() {
        let lstProductGrps = [];
        if ( this.data.productGroups === undefined) return lstProductGrps;

        for (var i = 0;i < this.data.productGroups.length;i++) {
            if ( i == 0 && this.selectedProductGroup == undefined) {
                this.selectedProductGroup = this.data.productGroups[i];
                this.readProducts(this.selectedProductGroup);
            }
                
            lstProductGrps.push({value: this.data.productGroups[i] , 
                            label: this.data.productGroups[i]});
        }
        /*
        if ( this.selectedProductGroup.includes('Save Wrap') )
            this.maxNTASelection = 1;       // Only 1 NTA per Wrap Ver
        else
            this.maxNTASelection = 999;       // many NTA per Ver
        */
        return lstProductGrps;

    }
    loadmarketOptions(){
        let lstMarketOptions = [];
        if ( this.mailingJobs.length == undefined || this.mailingJobs.length  == 0) return lstMarketOptions;

        for (var i = 0;i < this.mailingJobs.length;i++) {
            
            // Assign Local Market as Default Market, If Not Already Selected
            
            if ( this.selectedMailingMarket == undefined && this.mailingJobs[i].ZVP_Franchise__c == this.data.account.ZVP_Franchise__c ) {
                
                this.selectedMailingMarket = this.data.account.ZVP_Franchise__c;
                console.log('Local Market Defaulted:' + this.selectedMailingMarket);
            }
            
        }

        if ( this.selectedMailingMarket == undefined && this.mailingJobs[0].ZVP_Franchise__c != undefined){
            this.selectedMailingMarket = this.mailingJobs[0].ZVP_Franchise__c;       // First Market
            console.log('First Market Defaulted:' + this.selectedMailingMarket);
        }

        for (var i = 0;i < this.mailingJobs.length;i++) {

            if (!lstMarketOptions.some(item => item.value === this.mailingJobs[i].ZVP_Franchise__c)) {
                lstMarketOptions.push({value: this.mailingJobs[i].ZVP_Franchise__c , 
                    label: this.mailingJobs[i].ZVP_Job_Franchise_Display_Name__c});
            } 
            
        }
        
        
        


        /*
        let defaultMarket;
        for (var i = 0;i < this.mailingJobs.length;i++) {
            
            
            if (!lstMarketOptions.some(item => item.value === this.mailingJobs[i].ZVP_Franchise__c)) {
                lstMarketOptions.push({value: this.mailingJobs[i].ZVP_Franchise__c , 
                    label: this.mailingJobs[i].ZVP_Job_Franchise_Display_Name__c});
            } 
            // Assign Local Market as Default Market, If Not Already Selected
            if ( this.selectedMailingMarket != undefined){
                defaultMarket = this.selectedMailingMarket;
            }
            else if ( this.selectedMailingMarket == undefined && this.mailingJobs[i].ZVP_Franchise__c == this.data.account.ZVP_Franchise__c ) {
                
                defaultMarket = this.data.account.ZVP_Franchise__c;
                console.log('defaultMarket:' + defaultMarket);  
                this.selectedMailingMarket = defaultMarket;
            }
            
        }
        
        if ( defaultMarket == undefined && this.mailingJobs[0].ZVP_Franchise__c != undefined){
            defaultMarket = this.mailingJobs[0].ZVP_Franchise__c;       // First Market
        }
        
        // Assign Default Market and Read Jobs
        if ( defaultMarket != undefined){
            const selectElement = this.template.querySelector('lightning-select');
            if ( selectElement != undefined)
                selectElement.value = defaultMarket;

            this.selectedMailingMarket = defaultMarket;
           
        }
         
        */
        this.readjobData(this.selectedMailingMarket);   // Select Local Market Jobs

       
        this.marketOptions = lstMarketOptions;
        
    }

    readMailingJobs() {
        this.isLoading = true;
        this.createQuoteBundle();
        
        
    getMailingJobs({
            productGroup: this.selectedProductGroup,
            productOptId: this.selectedProduct
        })
        .then(result => {
            this.mailingJobs = result.jobs;
            const loczipNTAMap = new Map();
            for (const record2 of result.ntarouts) {
                
                const [zipcode, franNTA] = record2.split(':');
                console.log(zipcode); // Zip
                console.log(franNTA); // Fran-NTA

               if ( loczipNTAMap.get(zipcode) == undefined) {
               loczipNTAMap.set(zipcode, franNTA);
               }
               else {
                   let locNTA = loczipNTAMap.get(zipcode);
                   if ( !locNTA.includes(franNTA))     // Add Once
                        locNTA = locNTA + ', ' + franNTA;
                    loczipNTAMap.set(zipcode, locNTA);
               }

               // console.log('zipntaMap:' + JSON.stringify(this.zipntaMap.get(record2.ZVP_ZIP_Code__c)));
            }
            this.zipntaMap = loczipNTAMap;
            console.log(JSON.stringify(this.mailingJobs));
            console.log(JSON.stringify(this.zipntaMap));
            const tempjobsMap = new Map();
            for (const record of this.mailingJobs) {
                tempjobsMap.set(record.Id, record);
            }
            console.log(tempjobsMap);
            this.jobsMap = tempjobsMap;
            this.loadmarketOptions();
            this.isLoading = false;
            
        })
        .catch(error => {
            this.isLoading = false;
            this.error = error;
            this.message = error.body.message;
           
        });
    }
    
    createQuoteBundle() {
        this.isLoading = true;
        this.counter = this.counter + 1;     // Add Call Counter
        createQuoteBundle({
            recordId : this.recordId,
            accountId: this.data.account.Id,
            productGroup: this.selectedProductGroup,
            productOptId: this.selectedProduct,
            quote: this.quoteRecord,
            frequency: this.frequency,
            CCOAllowed: this.CCOAllowed,
            CCODealPrice: this.CCODealPrice,
            CCODealValue: this.CCODealValue,
            counter: this.counter ,
            bundleNumber : this.bundleNumber 
        })
        .then(result => {
            console.log(JSON.stringify(result));
            //this.isLoading = false;
            if ( this.selectedProductGroup === 'I will Choose Later') {
                //this.pageNumber = 3;
                this.isLoading = true;
                this.callSaveDistribution();     // Call to Get Quote and Display on 3rd Page
            }
            
        })
        .catch(error => {
            this.isLoading = false;
            this.error = error;
            this.message = error.body.message;
            
        });
    }
    handleMarketChange(event) {
        this.selectedMailingMarket = event.target.value;
        console.log('selectedMailingMarket:' + this.selectedMailingMarket);
        this.selectedJob = undefined;
        this.readjobData(this.selectedMailingMarket);

        // Reload All Selected Jobs
        this.jobselectedrows = [];  
        let my_ids2 = [];
        
        for (var i = 0;i < this.selectedDistribution.length;i++) {
            my_ids2.push(this.selectedDistribution[i].ZVP_Job__c);  // Prefill Selected Jobs
            for(let j = 0;j < this.jobdata.length;j++) {
                if (this.jobdata[j].Id == this.selectedDistribution[i].ZVP_Job__c) {
                    this.selectedJob = this.jobdata[j].Id;  // Assign Curr Job 
                    this.readNTAsSelectedJob(this.selectedJob); // Select Job and read NTAs and Prefill Selected NTAs
                }
            }
           
        }
        this.jobselectedrows = my_ids2;

        
    }


    handlejobrowSelected(event) {
        //console.log('handlejobrowSelected:' + JSON.stringify(event));

        const selectedRows = event.detail.selectedRows;
        // Display that fieldName of the selected rows
        for (let i = 0; i < selectedRows.length; i++) {
           // alert('You selected: ' + selectedRows[i].Name);
            this.selectedJob = selectedRows[i].Id;
        }
        this.readNTAsSelectedJob(this.selectedJob);
        



    }
    readNTAsSelectedJob(jobid){
        console.log('jobSelected:' + jobid);
        this.readJobNTAData(jobid);

        // Reload All Selected NTAs
        this.ntaselectedrows = [];  
        let my_ids = [];
        // Same Version NTAs Prefill Selected NTAs
        for (var i = 0;i < this.selectedDistribution.length;i++) {
            if ( this.selectedDistribution[i].Version === this.versionName){
                my_ids.push(this.selectedDistribution[i].Id);
            }
                
        }
        this.ntaselectedrows = my_ids;
    }
    readjobData(mailingMarket){
        let jobs = [];
        if ( mailingMarket != undefined ) {
        for (var i = 0;i < this.mailingJobs.length;i++) {
            if (this.mailingJobs[i].ZVP_Franchise__c == mailingMarket) {
                //if ( i == 0 && this.selectedJob == undefined) {
                //    this.selectedJob = this.mailingJobs[i].Id;
                //}
                jobs.push(this.mailingJobs[i]);
            }   // For a Market Selecetd
            
        }   // All Jobs 
        }

        this.jobdata = jobs;
    }

    handlejobNTArowSelected(event) {
        this.selectedJobNTAs = [];
        const selectedRows = event.detail.selectedRows;
        console.log('selectedProductName :' + JSON.stringify(this.selectedProductName ));
        // Validate Save Wrap Only 1 NTA per Version
        if ( this.selectedProductGroup.includes('Save Wrap') && selectedRows.length > 1 ){
            alert('Save Wrap only allows 1 NTA per Version. newly selected NTA not added.');
            return; 
        }

        // Validate Front, Back Covers have 1 NTA for each Version
        const bookTypes = new Set();

        if (this.selectedProductName.includes('CL-FCOVER') || this.selectedProductName.includes('CL-BCOVER')) {
            // Find Book Types from Selected Distribution and Selected Rows
            for ( let i = 0; i < this.selectedDistribution.length; i++) {  
                if ( this.selectedDistribution[i].Version === this.versionName) { 
                    const info = this.selectedDistribution[i].ZVP_Job_NTA_Info_Display__c || '';
                    console.log('selectedDistribution Job NTA:', info);

                    if (info.includes('Clipp')) bookTypes.add('Clipp');
                    if (info.includes('Integrated')) bookTypes.add('Integrated');
                }
            }
            for (let i = 0; i < selectedRows.length; i++) {
                const info = selectedRows[i].ZVP_Job_NTA_Info_Display__c || '';
                console.log('selectedRow Job NTA:', info);

                if (info.includes('Clipp')) bookTypes.add('Clipp');
                if (info.includes('Integrated')) bookTypes.add('Integrated');
            }

            console.log('bookTypes:', [...bookTypes]);

            if (bookTypes.size > 1) {
                alert(
                    this.selectedProductName +
                    ' : Art versions can only be used for one distribution type. Integrated and Legacy books require separate art versions. newly selected NTA not added.'
                );
                return;
            }
        }

        /*
        for (var i = 0; i < this.jobNTAdata.length; i++) {
            if ( this.selectedProductName.includes('Front Cover') && this.jobNTAdata[i].ZVP_Job_NTA_Info_Display__c == 'Back Cover' && this.ntaselectedrows.includes(this.jobNTAdata[i].Id) ) {
                alert('Front Cover and Back Cover NTAs cannot be selected together for the same Version. newly selected NTA not added.');
                return;
            }
*/
        // Find the Min Max Cycles and Validate
        if ( selectedRows.length > 0 ) {
            let currJobId = this.selectedJob;
            let locminCycle = this.minCycle;
            let locmaxCycle = this.maxCycle;
             if ( this.jobsMap.get(currJobId) != undefined ) {
                 if ( this.jobsMap.get(currJobId).ZVP_MP_CYCLE__c != undefined) {
                     if ( (this.jobsMap.get(currJobId).ZVP_MP_CYCLE__c < locminCycle) || (locminCycle == undefined) ) {
                          locminCycle = this.jobsMap.get(currJobId).ZVP_MP_CYCLE__c;
                     }
                     if ( (this.jobsMap.get(currJobId).ZVP_MP_CYCLE__c > locmaxCycle) || (locmaxCycle == undefined) ) {
                          locmaxCycle = this.jobsMap.get(currJobId).ZVP_MP_CYCLE__c;
                     }
                     console.log('locminCycle:' + locminCycle);
                     console.log('locmaxCycle:' + locmaxCycle);
                     
                 }
             }
 
             let cyclediff = locmaxCycle - locminCycle;
             if ( cyclediff > 50 ) {
                 alert('Job: ' + this.jobsMap.get(currJobId).Name +  ' is not within the same CYCLE of other jobs selected. Maximum 5 Cycles gap allowed.');
                 return;
             }
 
             this.minCycle = locminCycle;
             this.maxCycle = locmaxCycle;
        }
        // Add New Selected Job-NTAs to the Selected Job-NTAs Array
        for (let i = 0; i < selectedRows.length; i++) {
            console.log('Job NTA:' + selectedRows[i].Name);
            
            this.selectedJobNTAs.push({...selectedRows[i],Version: this.versionName});
            
            
        }
        console.log('Job NTAs:' + JSON.stringify(this.selectedJobNTAs));

                // Remove the Old Job-NTAs for Selected Job/Version and Add new Selected Job-NTAs
                const updatedArray = this.selectedDistribution.filter(item => !(item.ZVP_Job__c === this.selectedJob && item.Version === this.versionName));
                this.selectedDistribution = updatedArray;
        
                this.selectedDistribution.push(...this.selectedJobNTAs);

                this.readNTAsSelectedJob(this.selectedJob);     // Re-evaluate Selected NTAs

                console.log('selectedDistribution:' + JSON.stringify(this.selectedDistribution));
                this.totalDistQty = 0;
                for ( let i = 0; i < this.selectedDistribution.length; i++) {   
                    this.totalDistQty += this.selectedDistribution[i].ZVP_NTA_Qty__c;
                }
        
    }

    readJobNTAData(jobId){
        this.jobNTAdata = [];
        let jobNTAs = [];
        let fileterjobNTAs = [];
        if ( jobId != undefined ) {
        for (var i = 0;i < this.jobdata.length;i++) {
            if (this.jobdata[i].Id == jobId) {
                if ( this.jobdata[i].Job_NTAs__r != undefined)
                    jobNTAs = this.jobdata[i].Job_NTAs__r;
                
            } 
        }   // All Jobs 
        
        console.log('zipFranNTAs:' + JSON.stringify(this.zipFranNTAs));
        // Add All NTAs to View if No Search Filter 
        // If Search Key has Value then Compare with Job NTA Name, NTA Desc, Boo/Issue add to List
        // If Fran NTA Zip Code is with in the Zip Code's Franchise NTAs Add to List
        for ( var i = 0;i < jobNTAs.length;i++) {
            if ( this.nta_searchkey == undefined || this.nta_searchkey == '' ) {
                fileterjobNTAs.push( jobNTAs[i]);
            } else if ( jobNTAs[i].Name.toLowerCase().includes(this.nta_searchkey.toLowerCase()) ||
                        ( jobNTAs[i].ZVP_NTA_Desc__c != undefined && jobNTAs[i].ZVP_NTA_Desc__c.toLowerCase().includes(this.nta_searchkey.toLowerCase()) ) ||
                        ( jobNTAs[i].ZVP_Legacy_Issue__c !=  undefined && jobNTAs[i].ZVP_Legacy_Issue__c.toLowerCase().includes(this.nta_searchkey.toLowerCase()) ) ||
                        this.zipFranNTAs.includes(jobNTAs[i].ZVP_FranchiseNTA_Lookup__r.Name) ) {
                fileterjobNTAs.push( jobNTAs[i]);
                 }
            }
        }
        this.jobNTAdata = fileterjobNTAs;
    }
    handleCCODealPriceChange(event) {
        this.CCODealPrice = event.target.value;
        console.log('CCODealPrice:' + this.CCODealPrice);
    }
    handleCCODealValueChange(event) {
        this.CCODealValue = event.target.value;
        console.log('CCODealValue:' + this.CCODealValue);
    }
    
    handleSaveDistribution() {
        this.callSaveDistribution();
    }
    handleNtasearch(event) {
        this.nta_searchkey = event.target.value;
        console.log('nta_searchkey:' + this.nta_searchkey);
        this.zipFranNTAs = '';
        if ( this.nta_searchkey != undefined){
            if ( this.nta_searchkey.length >= 5 ) {
                this.zipFranNTAs = this.zipntaMap.get(this.nta_searchkey);
            }
        }
        if (this.zipFranNTAs == undefined)
            this.zipFranNTAs = '';
        console.log('zipFranNTAs:' + this.zipFranNTAs + ':' + this.nta_searchkey );

        //if ( this.nta_searchkey.length >= 2 ) {
            this.readJobNTAData(this.selectedJob);
        //}
        
    }

    callSaveDistribution() {
        console.log('Saving');
        this.message = undefined;
        
        console.log('selectedDistribution:' + JSON.stringify(this.selectedDistribution));
        this.isLoading = true;
        addDistribution({
            accountId: this.data.account.Id,
            productGroup: this.selectedProductGroup,
            jobNTASel: this.selectedDistribution,
            startDateTime: this.startDateTime,
            bundleNumber: this.bundleNumber 
        })
        .then(result => {
            console.log(JSON.stringify(result));
            this.quoteRecord = result;      // Quote Return 
            if ( this.quoteRecord != undefined ){
                this.pageNumber = 3;


            }
            else {
                this.pageNumber = 2;
                this.message = ': Quote Creation in-Progress. Wait for 30 Seconds and Save again.';
                if ( this.selectedProductGroup === 'I will Choose Later') {
                    this.pageNumber = 1;        // First Screen and Wait
                }
            }
               
            
            console.log('pageNumber:' + this.pageNumber);
            this.isLoading = false;
        })
        .catch(error => {
            this.isLoading = false;
            this.error = error;
            this.message = error.body.message;
            if ( this.message.includes('CPU')) {
                this.message += ': Quote Creation in-Progress. Wait for 30 Seconds and Save again.';
            }
            
        });

        
 
    }
    handleClearJobNTAs() {
        this.selectedDistribution = [];
        this.selectedJob = undefined;
        this.selectedJobNTAs = undefined;
        this.minCycle = undefined;
        this.maxCycle = undefined;
        this.ntaselectedrows = [];
        this.totalDistQty = 0;

    }
    handleVersionChange(event) {
        if ( this.versionName !== event.detail.value ) {
            this.jobSelected = undefined;
            this.ntaselectedrows = [];
        }
        this.versionName = event.detail.value;
    }
    handleFrequencyChange(event) {
        this.frequency = event.detail.value;
    }
    get quoteIdUrl(){
        if (this.quoteRecord !== undefined && this.quoteRecord.Id !== undefined)
            return '/' + this.quoteRecord.Id;

    }
    handleFinish(event) {
        if (this.quoteRecord !== undefined && this.quoteRecord.Id !== undefined) {

            let targetUrl = '/apex/sbqq__sb?id=' + this.quoteRecord.Id + '#quote/le?qId=' + this.quoteRecord.Id;
            
                this[NavigationMixin.Navigate]({
                    type: 'standard__webPage',
                    attributes: {
                        url: targetUrl
                    }
                });
            

                
            /*
            this[NavigationMixin.Navigate]({
                type: 'standard__recordPage',
                attributes: {
                    recordId: this.quoteRecord.Id,
                    actionName: 'view'
                }
            }); 
            */
         }
        }
    
    handleAddnewBundle(event) {
        this.selectedMailingMarket = undefined;
        this.selectedProductGroup = undefined;
        this.selectedProduct = undefined;
        this.selectedDistribution = [];
        this.selectedJob = undefined;
        this.selectedJobNTAs = undefined;
        this.jobdata = undefined;
        this.jobNTAdata = undefined;
        this.mailingJobs = [];
        this.frequecydisable = true;        // No Changes to Frequency during Bundle creation
        this.CCOAllowed = false;
        this.CCODealPrice = undefined;
        this.CCODealValue = undefined;
        this.pageNumber = 1;    // Back to Product Select
        this.minCycle = undefined;
        this.maxCycle = undefined;
        this.ntaselectedrows = [];
        this.counter = 0;
        this.totalDistQty = 0;
        this.isAddBundleDisabled = true;
    }

    handlejobNtaEntry(event) {
        this.jobNtaEntry = event.detail.value;
        console.log('Change jobNtaEntry:' + this.jobNtaEntry);
        
    }

    handlejobNtaEntryblur(event) {

        console.log(' Blur jobNtaEntry:' + this.jobNtaEntry);
        if ( this.jobNTAdata == undefined) return;  // No Jobs to Match 
        if ( this.jobNtaEntry == undefined || this.jobNtaEntry == '') return;   // No Data in NTA Entry

        // Clean the NTA Entry and Find the List of NTAs
        let myNTAArray = [];
        if ( this.jobNtaEntry !== undefined && this.jobNtaEntry !== '') {
            this.jobNtaEntry = this.jobNtaEntry.toUpperCase(); 
            this.jobNtaEntry = this.jobNtaEntry.replace(' ', ',').replace(/\s+/g, ',').replace(/,+/g, ','); // Repalce Space with Comma
            
            myNTAArray = this.jobNtaEntry.split(",");
            console.log('myNTAArray:' + myNTAArray);
            for (let i = 0; i < myNTAArray.length; i++) {
                console.log(myNTAArray[i]);
              }
        }
        // Match Each NTA in the List with JOb-NTAs and Add to Selected Distribution if found
        let matchFound = false;
        let ntaNotFound = false;
        for (var i = 0; i < this.jobNTAdata.length; i++) {
            //console.log(this.jobNTAdata[i].Name.split('-')[0]);
            let nta = this.jobNTAdata[i].Name.split('-')[1];
            //console.log(nta);
            if ( myNTAArray.includes(nta) ) {
                if (   this.ntaselectedrows.includes(this.jobNTAdata[i].Id) == false) {
                    console.log('Job NTA Matched:' + this.jobNTAdata[i].Name );
                    this.selectedDistribution.push({...this.jobNTAdata[i],Version: this.versionName});
                    matchFound = true;
                }
                this.jobNtaEntry = this.jobNtaEntry.replace(nta,'');    // Remove NTA from List
            }
            else {
                ntaNotFound = true; 
            }
        }   // all Job NTS
        
        
        this.jobNtaEntry = this.jobNtaEntry.replace(/,+/g, ' ').replace(/\s+/g, ' ').trim();; // Repalce Space with Comma

        if ( ntaNotFound == true && this.jobNtaEntry !== '') {
           
            this.dispatchEvent(new ShowToastEvent({
                title: 'Invalid NTA(s)',
                message: 'NTA(s) NOT Found for: ' + this.jobNtaEntry + '. Please enter valid NTA(s).',
                variant: 'error'
            }));

        }

        if ( matchFound == true ){
            this.readNTAsSelectedJob(this.selectedJob);
            
            this.totalDistQty = 0;
                for ( let i = 0; i < this.selectedDistribution.length; i++) {   
                    this.totalDistQty += this.selectedDistribution[i].ZVP_NTA_Qty__c;
                }
        }
        
//        
       
    }   // End of Blur

    
}