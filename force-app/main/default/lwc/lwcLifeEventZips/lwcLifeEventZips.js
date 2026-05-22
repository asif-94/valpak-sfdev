import { LightningElement, wire, api, track } from 'lwc';
import getDynamicTableDataList from '@salesforce/apex/DynamicLWCDataTableController.GetWrapperOfSObjectFieldColumnActionValues';
import getDma from '@salesforce/apex/LifeEventZipsController.getDmaOptions';
import getFranchise from '@salesforce/apex/LifeEventZipsController.getFranchiseOptions';
import getState from '@salesforce/apex/LifeEventZipsController.getStateOptions';
import getCbsa from '@salesforce/apex/LifeEventZipsController.getCbsaOptions';
import getCounty from '@salesforce/apex/LifeEventZipsController.getCountyOptions';
import getCity from '@salesforce/apex/LifeEventZipsController.getCityOptions';
import getUpdateDate from '@salesforce/apex/LifeEventZipsController.getUpdateDate';

export default class LwcLifeEventZips extends LightningElement {

    //Table
    @track DataTableResponseWrappper;
    @track fullProgramResults;
    @track filteredResults = [];
    @track selectedRecords = [];
    @track selectedZips = [];
    @track sortBy;
    @track sortDirection;
    @track loaded = true;
    @track programSelected = false;
    @track showFinalTable = false;
    @track showCountyFilter = false;
    @track showCityFilter = false;
    @track navigation = false;
    @track updateDate;
    @track hrefdata;
    //Filters
    @track DmaOptions;
    @track l_Dmas;
    @track CbsaOptions;
    @track l_CBSAs;  
    @track CountyOptions;
    @track l_Counties;
    @track CityOptions;
    @track l_Cities;
    @track StateOptions;
    @track l_States;
    @track FranchiseOptions;
    @track l_Franchises;   
    @track selectedProgram;
    @track selectedDMAs = [];
    @track selectedCBSAs = [];
    @track selectedCounties = [];
    @track selectedCities = [];
    @track selectedStates = [];
    @track selectedFranchises = [];
    @track searchZips = [];
    

    //Sums
    @track sums = [];
    @track recordsCount = 0;
    @track HomeAnniversary2TouchLastMailingSum =  0;
    @track NewMoversAllLastMoSum =  0;
    @track NewMoversNewLastMoSum =  0;
    @track NewHomeowners1TouchLastMo300KSum =  0;
    @track BirthdayMenLastMoSum =  0;
    @track BirthdayWomenLastMoSum =  0;
    @track Medicare5Touch_LastMailingSum =  0;
    @track NewHomeowners1TouchLastMo500KSum =  0;
    @track Medicare3Touch_LastMailingSum =  0;
    @track NewHomeowners2TouchLastMailingSum =  0;
    @track HomeAnniversary1TouchLastMailingSum =  0;
    @track NewHomeowners1TouchLastMailingSum =  0;
    @track HomeInsWarranty2TouchLastMailingSum =  0;
    @track HomeInsWarranty1TouchLastMailingSum =  0;
    @track RetirementFunds1TouchLastMailingSum =  0;
    @track RetirementFunds2TouchLastMailingSum =  0;
    @track NewHomeowners1TouchAvgSum = 0;
    @track NewHomeowners2TouchAvgSum = 0;
    @track BirthdayWomenAvgPerMoSum = 0;
    @track BirthdayMenAvgPerMoSum = 0;
    @track RetirementFunds2TouchAvgSum = 0;
    @track NewMoversNewAvgPerMoSum = 0;
    @track HomeAnniversary2TouchAvgSum = 0;
    @track NewMoversAllAvgPerMoSum = 0;
    @track RetirementFunds1TouchAvgSum = 0;
    @track HomeInsWarranty1TouchAvgSum = 0;
    @track HomeAnniversary1TouchAvgSum = 0;
    @track HomeInsWarranty2TouchAvgSum = 0;
    @track Medicare3TouchAvgSum = 0;
    @track Medicare5TouchAvgSum = 0;
    @track Medicare1TouchSum = 0;
    



    //pagination
    pageNumber = 1;
    pageSize = 15;
    
/****************************************************************************************************************
 * Build filter options
 ****************************************************************************************************************/

    //program value should be table name
    get programOptions() {
        return [
            { label: 'Birthday-Female', value: 'Life_Event_Zips_Birthday_Female' },
            { label: 'Birthday-Male', value: 'Life_Event_Zips_Birthday_Male' },
            { label: 'New Homeowners', value: 'Life_Event_Zips_New_Homeowners' },
            { label: 'New Movers', value: 'Life_Event_Zips_New_Movers' },
            { label: 'Medicare', value: 'Life_Event_Zips_Medicare' },
            { label: 'Home Anniversary', value: 'Life_Event_Zips_Home_Anniversary' },
            { label: 'Insurance and Warranty', value: 'Life_Event_Zips_Insurance_and_Warranty' },
            { label: 'Retirement Funds', value: 'Life_Event_Zips_Retirement_Funds' }
        ];
    }



    
    @wire(getDma, {})
    wiredDmaOptions({ error, data }) {
        if (data) {
            try {
                this.l_Dmas = data; 
                let options = [];
                 
                for (var key in data) {
                    options.push({ label: data[key].ZVP_DMA_Name__c, value: data[key].ZVP_DMA_Name__c  });
                }
                this.DmaOptions = options;
                 
            } catch (error) {
                console.error('getDma error here', error);
            }
        } else if (error) {
            console.error('getDma error here', error);
        }
    }
    

    @wire(getCbsa, {})
    wiredCbsaOptions({ error, data }) {
        if (data) {
            try {
                this.l_CBSAs = data; 
                let options = [];
                for (var key in data) {
                    options.push({ label: data[key].ZVP_CBSA__c, value: data[key].ZVP_CBSA__c  });
                }
                this.CbsaOptions = options;   
            } catch (error) {
                console.error('getCbsa error here', error);
            }
        } else if (error) {
            console.error('getCbsa error here', error);
        }
    }

    @wire(getFranchise, {})
    wiredFranchiseOptions({ error, data }) {
        if (data) {
            try {
                this.l_Franchises = data; 
                let options = [];
                 
                for (var key in data) {
                    options.push({ label: data[key].FranchiseOption, value: data[key].FranchiseName  });
                }
                this.FranchiseOptions = options;

            } catch (error) {
                console.error('getFranchise error here', error);
            }
        } else if (error) {
            console.error('getFranchise error here', error);
        }
    }

    @wire(getState, {})
    wiredStateOptions({ error, data }) {
        if (data) {
            try {
                this.l_States = data; 
                let options = [];
                 
                for (var key in data) {
                    options.push({ label: data[key].ZVP_State__c, value: data[key].ZVP_State__c  });
                }
                this.StateOptions = options;
                 
            } catch (error) {
                console.error('getState error here', error);
            }
        } else if (error) {
            console.error('getState error here', error);
        }
    }

    getCityOptions(){
        getCity({stateList: this.selectedStates})
            .then(result => {
                this.l_Cities = result; 
                this.error = undefined;
                let options = [];
                
                for (var key in result) {
                    options.push({ label: result[key].ZVP_City__c, value: result[key].ZVP_City__c  });
                }
                this.CityOptions = options;

                const multiCombobox = this.template.querySelector('[data-id="city"]');
                multiCombobox.refreshOptions(this.CityOptions);
            })
            .catch(error => {
                this.error = error;
                this.l_Cities = undefined;
            });
    }

    getCountyOptions(){
        getCounty({stateList: this.selectedStates})
            .then(result => {
                this.l_Counties = result; 
                this.error = undefined;
                let options = [];

                for (var key in result) {
                    options.push({ label: result[key].ZVP_County_Name__c, value: result[key].ZVP_County_Name__c  });
                }
                this.CountyOptions = options; 

                const multiCombobox = this.template.querySelector('[data-id="county"]');
                multiCombobox.refreshOptions(this.CountyOptions);

            })
            .catch(error => {
                this.error = error;
                this.l_Counties = undefined;
            });
    }

    get showDma(){
        return (this.DmaOptions && this.programSelected);
    }

    get showFranchise(){
        return (this.FranchiseOptions && this.programSelected);
    }

    get showCbsa(){
        return (this.CbsaOptions && this.programSelected);
    }

    get showState(){
        return (this.StateOptions && this.programSelected);
    }

    get showCounty(){
        return (this.CountyOptions && (this.selectedStates.length>0 || this.selectedCounties.length>0));
    }

    get showCity(){
        return (this.CityOptions && (this.selectedStates.length>0 || this.selectedCities.length>0));
    }

    @wire(getUpdateDate, {}) updateDate;


/****************************************************************************************************************
 * Get Zip Code data
 ****************************************************************************************************************/
    @wire(getDynamicTableDataList, {TableName: '$selectedProgram', SortCol: true})
    wiredZipCodes({ error, data }) 
    {
        //this.loaded = false;
        if(data) 
        {
           console.log('data returned');
            let sObjectRelatedFieldListValues = [];
            
           for (let row of data.lstDataTableData) 
           {
                const finalSobjectRow = {}
                let rowIndexes = Object.keys(row); 
                rowIndexes.forEach((rowIndex) => 
                {
                    const relatedFieldValue = row[rowIndex];
                    if(relatedFieldValue.constructor === Object)
                    {
                        this._flattenTransformation(relatedFieldValue, finalSobjectRow, rowIndex)        
                    }
                    else
                    {
                        finalSobjectRow[rowIndex] = relatedFieldValue;
                    }
                    
                });
                sObjectRelatedFieldListValues.push(finalSobjectRow);
            }
            this.DataTableResponseWrappper = data;
            this.fullProgramResults = sObjectRelatedFieldListValues;
            this.filteredResults = sObjectRelatedFieldListValues;  
            this.loaded = true;
            this.error = undefined;
            this.handleFilterChange();

        } 
        else if (error) 
        {
            this.error = error;
            this.loaded = true;
        }
    }
    
    _flattenTransformation = (fieldValue, finalSobjectRow, fieldName) => 
    {        
        let rowIndexes = Object.keys(fieldValue);
        rowIndexes.forEach((key) => 
        {
            let finalKey = fieldName + '.'+ key;
            finalSobjectRow[finalKey] = fieldValue[key];
        })
    }

/****************************************************************************************************************
 * Handle Filter Changes
 ****************************************************************************************************************/
    handleFilterChange(){
        //first filter search must be from full program results
        //rest filter filteredResults
        this.navigation = true;
        //States -- MUST BE FIRST since uses fullProgramResults
        var allStates = [];
        var singleState = [];
        if(this.selectedStates.length>0) {
            for(let i=0; i<this.selectedStates.length; i++){
                console.log(this.selectedStates[i]);
                singleState = this.fullProgramResults.filter(r => r.ZVP_State__c == this.selectedStates[i]);
                allStates.push.apply(allStates, singleState);
            } 
            this.filteredResults = allStates;
        } else {
            this.filteredResults = this.fullProgramResults;
        }

        //DMA
        var allDmas = [];
        var singleDma = [];
        if(this.selectedDMAs.length>0){
            for(let i=0; i<this.selectedDMAs.length; i++){
               // console.log(this.selectedDMAs[i]);
                singleDma = this.filteredResults.filter(r => r.ZVP_DMA_Name__c == this.selectedDMAs[i]);
                allDmas.push.apply(allDmas, singleDma);
            } 
            this.filteredResults = allDmas;
        }
        

        //CBSA 
        var allCbsas = [];
        var singleCbsa = [];
        if(this.selectedCBSAs.length>0){
            for(let i=0; i<this.selectedCBSAs.length; i++){
               // console.log(this.selectedCBSAs[i]);
               singleCbsa = this.filteredResults.filter(r => r.ZVP_CBSA__c == this.selectedCBSAs[i]);
                allCbsas.push.apply(allCbsas, singleCbsa);
            } 
            this.filteredResults = allCbsas;
        }

        //County 
        var allCounties = [];
        var singleCounty = [];
        if(this.selectedCounties.length>0){
            for(let i=0; i<this.selectedCounties.length; i++){
               // console.log(this.selectedCounties[i]);
               singleCounty = this.filteredResults.filter(r => r.ZVP_County_Name__c == this.selectedCounties[i]);
               allCounties.push.apply(allCounties, singleCounty);
            } 
            this.filteredResults = allCounties;
        }

        //City
        var allCities = [];
        var singleCity = [];
        if(this.selectedCities.length>0){
            for(let i=0; i<this.selectedCities.length; i++){
               // console.log(this.selectedCities[i]);
               singleCity = this.filteredResults.filter(r => r.ZVP_City__c == this.selectedCities[i]);
               allCities.push.apply(allCities, singleCity);
            } 
            this.filteredResults = allCities;
        }

        //Franchise 
        var allFranchises = [];
        var singleFranchise = [];
        if(this.selectedFranchises.length>0){
            for(let i=0; i<this.selectedFranchises.length; i++){
               console.log(this.selectedFranchises[i]);
               singleFranchise = this.filteredResults.filter(r => r.ZVP_Franchise_Name__c == this.selectedFranchises[i]);
               allFranchises.push.apply(allFranchises, singleFranchise);
            } 
            this.filteredResults = allFranchises;
        }

        //Zip
        var allZips = [];
        var singleZip = [];
        if(this.searchZips.length>0){
            for(let i=0; i<this.searchZips.length; i++){
               // console.log(this.searchZips[i]);
               singleZip = this.filteredResults.filter(r => r.Name == this.searchZips[i]);
               allZips.push.apply(allZips, singleZip);
            } 
            this.filteredResults = allZips;
        }

        this.pageNumber = 1;
        this.rowSelection();
        this.navigation = false;
    }

    handleProgramChange(event){
        console.log('handleProgramChange:' + JSON.stringify(event.detail));
        this.selectedProgram = event.detail.value;
        this.loaded = false;
        this.programSelected = true;
      //  this.handleFilterChange();
    }

    handleDmaChange(event) {
        console.log('dmas: '+ JSON.stringify(event.detail.payload.values));
        this.selectedDMAs = event.detail.payload.values;
        this.handleFilterChange();
    }

    handleCbsaChange(event) {
        console.log('Cbsas: '+ JSON.stringify(event.detail.payload.values));
        this.selectedCBSAs = event.detail.payload.values;
        this.handleFilterChange();
    }

    handleCountyChange(event) {
        console.log('Counties: '+ JSON.stringify(event.detail.payload.values));
        this.selectedCounties = event.detail.payload.values;
        this.handleFilterChange();
    }

    handleCityChange(event) {
        console.log('Cities: '+ JSON.stringify(event.detail.payload.values));
        this.selectedCities = event.detail.payload.values;
        this.handleFilterChange();
    }

    handleStateChange(event) {
        console.log('states: '+ JSON.stringify(event.detail.payload.values));
        this.selectedStates = event.detail.payload.values;

        this.getCityOptions(); 
        this.getCountyOptions();
        this.handleFilterChange();
    }

    handleFranchiseChange(event) {
        console.log('Franchises: '+ JSON.stringify(event.detail.payload.values));
        this.selectedFranchises = event.detail.payload.values;
        this.handleFilterChange();
    }

    handleZipSearch(event){
        console.log('handleZipSearch:' + JSON.stringify(event.target.value));
        var str = event.target.value;
        this.searchZips = str.split(/[\n, ]/); //convert to array

        console.log('split zips: ' + JSON.stringify(this.searchZips));
        this.searchZips = this.searchZips.filter(item => item.length == 5); //remove any zips not 5 char
        this.searchZips = [...new Set(this.searchZips)]; //remove dupes
        console.log('searchZips size:' + this.searchZips.length);

        this.handleFilterChange();
    }

    /* //not working
    clearFilters(event){
        this.selectedFranchises = [];
        this.handleFilterChange();
    }
    */

/****************************************************************************************************************
 * Sort
 ****************************************************************************************************************/
    handleSortdata(event) {
        // field name
        console.log('sort fieldName' + JSON.stringify(event.detail.fieldName));
        this.sortBy = event.detail.fieldName;
        var sortByFieldName =  this.sortBy;
        
        // sort direction
        this.sortDirection = event.detail.sortDirection;

        // calling sortdata function to sort the data based on direction and selected field
        this.loaded = false;
        let parseData = JSON.parse(JSON.stringify(this.filteredResults));
        this.filteredResults = this.sortData(sortByFieldName, event.detail.sortDirection, parseData);
        this.loaded = true;
        this.pageNumber = 1;
        this.navigation = true;
        this.rowSelection();
        this.navigation = false;
    }

    sortData(fieldname, direction, parseData) {

        // Return the value stored in the field
        let keyValue = (a) => { 
            return a[fieldname];
        };

        // checking reverse direction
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

/****************************************************************************************************************
 * Pagination
 ****************************************************************************************************************/
    nextPage(event) {
        this.navigation = true;
        this.pageNumber = Math.min(
        this.pageNumber + 1,
        this.maxPageNumber
        );
        this.rowSelection();
        this.navigation = false;
    }
    previousPage(event) {
        this.navigation = true;
        this.pageNumber = Math.max(1, this.pageNumber - 1);
        this.rowSelection();
        this.navigation = false;
    }
    firstPage(event) {
        this.navigation = true;
        this.pageNumber = 1;
        this.rowSelection();
        this.navigation = false;
    }
    lastPage(event) {
        this.navigation = true;
        this.pageNumber = this.maxPageNumber;
        this.rowSelection();
        this.navigation = false;
    }
    get maxPageNumber() {
        return Math.floor(
        (this.filteredResults.length + (this.pageSize - 1)) / this.pageSize
        );
    }
    get currentPage() {
        return this.filteredResults.slice(
          (this.pageNumber - 1) * this.pageSize,
          this.pageNumber * this.pageSize
        );
      }
    get bDisableFirst() {
        return this.pageNumber == 1;
    }

    get bDisableLast() {
        return this.pageNumber == this.maxPageNumber;
    }

/****************************************************************************************************************
 * Selected Zips
 * 
 * Variable help for myself
 * 
 * event.detail.selectedRows - currently selected rows on current page
 * selectedZips - set of final zip codes/ preselected zips in main table/ final table zips
 * updatedItemsSet - zips selected on current page
 * selectedItemsSet - maintained list selected zips
 * loadedItemsSet - current page zips
 ****************************************************************************************************************/
    rowSelection(event) {
        console.log('row selection called');
        console.log('---beginning selectedZips---'+JSON.stringify(this.selectedZips));
        this.showFinalTable = true;
        // List of selected items from the data table event.
        let updatedItemsSet = new Set();
        // List of selected items we maintain.
        let selectedItemsSet = new Set(this.selectedZips); 
        // List of items currently loaded for the current view.
        let loadedItemsSet = new Set();

        if(!this.navigation){
            
            this.currentPage.map((event) => {
                loadedItemsSet.add(event.Name);
            });


            if (event.detail.selectedRows) {
                event.detail.selectedRows.map((event) => {
                    updatedItemsSet.add(event.Name);
                });


                // Add any new items to the selection list
                updatedItemsSet.forEach((Name) => {
                    console.log('updatedItemsSet: ' + Name);
                    if (!selectedItemsSet.has(Name)) {
                        selectedItemsSet.add(Name);
                    }
                });        
            }

            loadedItemsSet.forEach((Name) => {
                //console.log('loadeditemset: ' + Name);
                if (selectedItemsSet.has(Name) && !updatedItemsSet.has(Name)) { 
                    // Remove any items that were unselected.
                    selectedItemsSet.delete(Name); 
                }
            });
        }
 
        this.selectedZips = [...selectedItemsSet]; 
        console.log('---end selectedZips---'+JSON.stringify(this.selectedZips));

        if(!this.navigation){
            this.buildFinalTable();            
        }

    }

    rowSelectionFinal(event) {
        // List of selected items from the data table event.
        let updatedItemsSet = new Set();
        if (event.detail.selectedRows) {
            event.detail.selectedRows.map((event) => {
                updatedItemsSet.add(event.Name);
            });
        }
        this.selectedZips = [...updatedItemsSet]; 
        console.log('---final selectedZips---'+JSON.stringify(this.selectedZips));

        this.buildFinalTable();

    }

    buildFinalTable(){
        var tempZip = [];
        var tempZipAll = [];

        for(let i = 0; i < this.selectedZips.length; i++){
            tempZip = this.fullProgramResults.filter(r => !this.selectedZips[i] || r.Name == this.selectedZips[i]);
            tempZipAll.push.apply(tempZipAll, tempZip);
        } 

        this.selectedRecords = tempZipAll;
        this.sums[0] = [];
        this.sums[0].Name = 'TOTALS';

        //this.recordsCount = this.selectedRecords.length;

        switch(this.selectedProgram){
            case 'Life_Event_Zips_Birthday_Female':
                this.BirthdayWomenLastMoSum = 0; //reset
                this.BirthdayWomenAvgPerMoSum = 0; //reset
                for (let i = 0; i < this.selectedRecords.length; i++) {
                    this.BirthdayWomenLastMoSum = this.BirthdayWomenLastMoSum + this.selectedRecords[i].ZVP_BirthdayWomenLastMo__c;
                    this.BirthdayWomenAvgPerMoSum = this.BirthdayWomenAvgPerMoSum + Math.round(this.selectedRecords[i].ZVP_BirthdayWomenAvgPerMo__c);
                }
                this.sums[0].ZVP_BirthdayWomenLastMo__c = this.BirthdayWomenLastMoSum;
                this.sums[0].ZVP_BirthdayWomenAvgPerMo__c = this.BirthdayWomenAvgPerMoSum;

            case 'Life_Event_Zips_Birthday_Male':
                this.BirthdayMenLastMoSum = 0; //reset
                this.BirthdayMenAvgPerMoSum = 0; //reset
                for (let i = 0; i < this.selectedRecords.length; i++) {
                    this.BirthdayMenLastMoSum = this.BirthdayMenLastMoSum + this.selectedRecords[i].ZVP_BirthdayMenLastMo__c;
                    this.BirthdayMenAvgPerMoSum = this.BirthdayMenAvgPerMoSum + Math.round(this.selectedRecords[i].ZVP_BirthdayMenAvgPerMo__c);
                }
                this.sums[0].ZVP_BirthdayMenLastMo__c = this.BirthdayMenLastMoSum;
                this.sums[0].ZVP_BirthdayMenAvgPerMo__c = this.BirthdayMenAvgPerMoSum;

            case  'Life_Event_Zips_New_Homeowners':
                this.NewHomeowners1TouchLastMailingSum = 0; //reset   
                this.NewHomeowners1TouchLastMo300KSum = 0; //reset
                this.NewHomeowners1TouchLastMo500KSum = 0; //reset
                this.NewHomeowners2TouchLastMailingSum = 0; //reset
                this.NewHomeowners1TouchAvgSum = 0; //reset
                this.NewHomeowners2TouchAvgSum = 0; //reset
                for (let i = 0; i < this.selectedRecords.length; i++) {
                    this.NewHomeowners1TouchLastMailingSum = this.NewHomeowners1TouchLastMailingSum + this.selectedRecords[i].ZVP_NewHomeowners1TouchLastMailing__c;   
                    this.NewHomeowners1TouchLastMo300KSum = this.NewHomeowners1TouchLastMo300KSum + this.selectedRecords[i].ZVP_NewHomeowners1TouchLastMo300K__c;  
                    this.NewHomeowners1TouchLastMo500KSum = this.NewHomeowners1TouchLastMo500KSum + this.selectedRecords[i].ZVP_NewHomeowners1TouchLastMo500K__c;  
                    this.NewHomeowners2TouchLastMailingSum = this.NewHomeowners2TouchLastMailingSum + this.selectedRecords[i].ZVP_NewHomeowners2TouchLastMailing__c;
                    this.NewHomeowners1TouchAvgSum = this.NewHomeowners1TouchAvgSum + Math.round(this.selectedRecords[i].ZVP_NewHomeowners1TouchAvg__c);  
                    this.NewHomeowners2TouchAvgSum = this.NewHomeowners2TouchAvgSum + Math.round(this.selectedRecords[i].ZVP_NewHomeowners2TouchAvg__c);    
                }
                this.sums[0].ZVP_NewHomeowners1TouchLastMailing__c = this.NewHomeowners1TouchLastMailingSum;
                this.sums[0].ZVP_NewHomeowners1TouchLastMo300K__c = this.NewHomeowners1TouchLastMo300KSum;
                this.sums[0].ZVP_NewHomeowners1TouchLastMo500K__c = this.NewHomeowners1TouchLastMo500KSum;
                this.sums[0].ZVP_NewHomeowners2TouchLastMailing__c = this.NewHomeowners2TouchLastMailingSum; 
                this.sums[0].ZVP_NewHomeowners1TouchAvg__c = this.NewHomeowners1TouchAvgSum;
                this.sums[0].ZVP_NewHomeowners2TouchAvg__c = this.NewHomeowners2TouchAvgSum; 

            case  'Life_Event_Zips_New_Movers':
                this.NewMoversAllLastMoSum = 0; //reset
                this.NewMoversNewLastMoSum = 0; //reset
                this.NewMoversAllAvgPerMoSum = 0; //reset
                this.NewMoversNewAvgPerMoSum = 0; //reset
                for (let i = 0; i < this.selectedRecords.length; i++) {
                    this.NewMoversAllLastMoSum = this.NewMoversAllLastMoSum + this.selectedRecords[i].ZVP_NewMoversAllLastMo__c;
                    this.NewMoversNewLastMoSum = this.NewMoversNewLastMoSum + this.selectedRecords[i].ZVP_NewMoversNewLastMo__c;
                    this.NewMoversAllAvgPerMoSum = this.NewMoversAllAvgPerMoSum + Math.round(this.selectedRecords[i].ZVP_NewMoversAllAvgPerMo__c);
                    this.NewMoversNewAvgPerMoSum = this.NewMoversNewAvgPerMoSum + Math.round(this.selectedRecords[i].ZVP_NewMoversNewAvgPerMo__c);
                }
                this.sums[0].ZVP_NewMoversAllLastMo__c = this.NewMoversAllLastMoSum;
                this.sums[0].ZVP_NewMoversNewLastMo__c = this.NewMoversNewLastMoSum;
                this.sums[0].ZVP_NewMoversAllAvgPerMo__c = this.NewMoversAllAvgPerMoSum;
                this.sums[0].ZVP_NewMoversNewAvgPerMo__c = this.NewMoversNewAvgPerMoSum;

            case  'Life_Event_Zips_Medicare':
                this.Medicare3Touch_LastMailingSum = 0; //reset
                this.Medicare5Touch_LastMailingSum = 0; //reset
                this.Medicare3TouchAvgSum = 0; //reset
                this.Medicare5TouchAvgSum = 0; //reset
                this.Medicare1TouchSum = 0; //reset
                for (let i = 0; i < this.selectedRecords.length; i++) {
                    this.Medicare3Touch_LastMailingSum = this.Medicare3Touch_LastMailingSum + this.selectedRecords[i].ZVP_Medicare3Touch_LastMailing__c;
                    this.Medicare5Touch_LastMailingSum = this.Medicare5Touch_LastMailingSum + this.selectedRecords[i].ZVP_Medicare5Touch_LastMailing__c;
                    this.Medicare3TouchAvgSum = this.Medicare3TouchAvgSum + Math.round(this.selectedRecords[i].ZVP_Medicare3Touch_Avg__c);
                    this.Medicare5TouchAvgSum = this.Medicare5TouchAvgSum + Math.round(this.selectedRecords[i].ZVP_Medicare5Touch_Avg__c);
                    this.Medicare1TouchSum = this.Medicare1TouchSum + this.selectedRecords[i].ZVP_Medicare1Touch_64Yr7Mo__c;
                }
                this.sums[0].ZVP_Medicare3Touch_LastMailing__c = this.Medicare3Touch_LastMailingSum;
                this.sums[0].ZVP_Medicare5Touch_LastMailing__c = this.Medicare5Touch_LastMailingSum;
                this.sums[0].ZVP_Medicare3Touch_Avg__c = this.Medicare3TouchAvgSum;
                this.sums[0].ZVP_Medicare5Touch_Avg__c = this.Medicare5TouchAvgSum;
                this.sums[0].ZVP_Medicare1Touch_64Yr7Mo__c = this.Medicare1TouchSum;

            case  'Life_Event_Zips_Home_Anniversary':
                this.HomeAnniversary1TouchLastMailingSum = 0; //reset
                this.HomeAnniversary2TouchLastMailingSum = 0; //reset
                this.HomeAnniversary1TouchAvgSum = 0; //reset
                this.HomeAnniversary2TouchAvgSum = 0; //reset
                for (let i = 0; i < this.selectedRecords.length; i++) {
                    this.HomeAnniversary1TouchLastMailingSum = this.HomeAnniversary1TouchLastMailingSum + this.selectedRecords[i].ZVP_HomeAnniversary1TouchLastMailing__c;
                    this.HomeAnniversary2TouchLastMailingSum = this.HomeAnniversary2TouchLastMailingSum + this.selectedRecords[i].ZVP_HomeAnniversary2TouchLastMailing__c;
                    this.HomeAnniversary1TouchAvgSum = this.HomeAnniversary1TouchAvgSum + Math.round(this.selectedRecords[i].ZVP_HomeAnniversary1TouchAvg__c);
                    this.HomeAnniversary2TouchAvgSum = this.HomeAnniversary2TouchAvgSum + Math.round(this.selectedRecords[i].ZVP_HomeAnniversary2TouchAvg__c);
                }
                this.sums[0].ZVP_HomeAnniversary1TouchLastMailing__c = this.HomeAnniversary1TouchLastMailingSum;
                this.sums[0].ZVP_HomeAnniversary2TouchLastMailing__c = this.HomeAnniversary2TouchLastMailingSum;
                this.sums[0].ZVP_HomeAnniversary1TouchAvg__c = this.HomeAnniversary1TouchAvgSum;
                this.sums[0].ZVP_HomeAnniversary2TouchAvg__c = this.HomeAnniversary2TouchAvgSum;

            case 'Life_Event_Zips_Insurance_and_Warranty':
                this.HomeInsWarranty1TouchLastMailingSum = 0; //reset
                this.HomeInsWarranty2TouchLastMailingSum = 0; //reset
                this.HomeInsWarranty1TouchAvgSum = 0; //reset
                this.HomeInsWarranty2TouchAvgSum = 0; //reset
                for (let i = 0; i < this.selectedRecords.length; i++) {
                    this.HomeInsWarranty1TouchLastMailingSum = this.HomeInsWarranty1TouchLastMailingSum + this.selectedRecords[i].ZVP_HomeInsWarranty1TouchLastMailing__c;
                    this.HomeInsWarranty2TouchLastMailingSum = this.HomeInsWarranty2TouchLastMailingSum + this.selectedRecords[i].ZVP_HomeInsWarranty2TouchLastMailing__c;
                    this.HomeInsWarranty1TouchAvgSum = this.HomeInsWarranty1TouchAvgSum + Math.round(this.selectedRecords[i].ZVP_HomeInsWarranty1TouchAvg__c);
                    this.HomeInsWarranty2TouchAvgSum = this.HomeInsWarranty2TouchAvgSum + Math.round(this.selectedRecords[i].ZVP_HomeInsWarranty2TouchAvg__c);
                }
                this.sums[0].ZVP_HomeInsWarranty1TouchLastMailing__c = this.HomeInsWarranty1TouchLastMailingSum;
                this.sums[0].ZVP_HomeInsWarranty2TouchLastMailing__c = this.HomeInsWarranty2TouchLastMailingSum;
                this.sums[0].ZVP_HomeInsWarranty1TouchAvg__c = this.HomeInsWarranty1TouchAvgSum;
                this.sums[0].ZVP_HomeInsWarranty2TouchAvg__c = this.HomeInsWarranty2TouchAvgSum;

            case  'Life_Event_Zips_Retirement_Funds':
                this.RetirementFunds1TouchLastMailingSum = 0; //reset
                this.RetirementFunds2TouchLastMailingSum = 0; //reset
                this.RetirementFunds1TouchAvgSum = 0; //reset
                this.RetirementFunds2TouchAvgSum = 0; //reset
                for (let i = 0; i < this.selectedRecords.length; i++) {
                    this.RetirementFunds1TouchLastMailingSum = this.RetirementFunds1TouchLastMailingSum + this.selectedRecords[i].ZVP_RetirementFunds1TouchLastMailing__c;
                    this.RetirementFunds2TouchLastMailingSum = this.RetirementFunds2TouchLastMailingSum + this.selectedRecords[i].ZVP_RetirementFunds2TouchLastMailing__c;
                    this.RetirementFunds1TouchAvgSum = this.RetirementFunds1TouchAvgSum + Math.round(this.selectedRecords[i].ZVP_RetirementFunds1TouchAvg__c);
                    this.RetirementFunds2TouchAvgSum = this.RetirementFunds2TouchAvgSum + Math.round(this.selectedRecords[i].ZVP_RetirementFunds2TouchAvg__c);
                }
                this.sums[0].ZVP_RetirementFunds1TouchLastMailing__c = this.RetirementFunds1TouchLastMailingSum;
                this.sums[0].ZVP_RetirementFunds2TouchLastMailing__c = this.RetirementFunds2TouchLastMailingSum;
                this.sums[0].ZVP_RetirementFunds1TouchAvg__c = this.RetirementFunds1TouchAvgSum;
                this.sums[0].ZVP_RetirementFunds2TouchAvg__c = this.RetirementFunds2TouchAvgSum;

        }

        tempZipAll.push.apply(tempZipAll, this.sums);
        this.selectedRecords = tempZipAll;
        console.log('selectedrecords length: ' + this.selectedRecords.length);
        console.log('selectedrecords Data: ' + JSON.stringify(this.selectedRecords));

    }

    async handleCopyZipsClick(event){
        let ZipList = this.selectedZips.join(",");
            
        if (navigator.clipboard && window.isSecureContext) {
            return navigator.clipboard.writeText(ZipList);
        } else {
            let textArea = document.createElement("textarea");
            textArea.value = ZipList;
            textArea.style.position = "fixed";
            textArea.style.left = "-999999px";
            textArea.style.top = "-999999px";
            document.body.appendChild(textArea);
            textArea.focus();
            textArea.select();
            return new Promise((res, rej) => {
                document.execCommand("copy") ? res() : rej();
                textArea.remove();
            });
        }
        }

        get dataCols(){
            return this.DataTableResponseWrappper.lstDataTableColumns;
        }
    
        get newfileName() {
            var filename = `${this.selectedProgram}.csv`.replace(" ", "_");
            return filename;
        }
        
/*
    async handleExportDataClick(event){
        
        let columnHeader = [];
        let jsonKeys = [];
        var dataColums = this.DataTableResponseWrappper.lstDataTableColumns;
        var jsonRecordsData  = this.selectedRecords;
        console.log(JSON.stringify(jsonRecordsData));
        //console.log(JSON.stringify(dataColums));
        for (let i = 0; i < dataColums.length; i++) { 
           // console.log(dataColums[i].fieldName);
            jsonKeys.push(dataColums[i].fieldName);
           // console.log(dataColums[i].label);
            columnHeader.push(dataColums[i].label);
        }
        console.log(jsonKeys);
        console.log(columnHeader);

        let csvIterativeData;  
        let csvSeperator  
        let newLineCharacter;  
        csvSeperator = ",";  
        newLineCharacter = "\n";  
        csvIterativeData = "";  
        csvIterativeData += columnHeader.join(csvSeperator);  
        csvIterativeData += newLineCharacter;  
        for (let i = 0; i < jsonRecordsData.length; i++) {  
        let counter = 0;  
        for (let iteratorObj in jsonKeys) {  
            let dataKey = jsonKeys[iteratorObj];  
            if (counter > 0) {  csvIterativeData += csvSeperator;  }  
            if (  jsonRecordsData[i][dataKey] !== null &&  
            jsonRecordsData[i][dataKey] !== undefined  
            ) {  csvIterativeData += '"' + jsonRecordsData[i][dataKey] + '"';  
            } else {  csvIterativeData += '""';  
            }  
            counter++;  
        }  
        csvIterativeData += newLineCharacter;  
        }  
        console.log("csvIterativeData", csvIterativeData);  
        this.hrefdata = "data:text/csv;charset=utf-8," + encodeURI(csvIterativeData);  

        var fileName = `${this.selectedProgram}.csv`.replace(" ", "_");
        
        var uri = `data:text/xls;charset=utf-8,${encodeURIComponent(csvIterativeData)}`;
        if (navigator.msSaveBlob) {
        // IE 10+
        var blob = new Blob([csv], { type: "text/csv;charset=utf-8;" });
        navigator.msSaveBlob(blob, fileName);
        } else {
        var link = document.createElement("a");
        link.setAttribute("download", fileName);
        link.href = uri;
        link.style = "visibility:visible";
        link.target = '_self';
        link.hidden = false;        // "visibility:hidden";
        link.click();
    }

    }
*/

    

}