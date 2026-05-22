import { LightningElement, api } from 'lwc';

export default class ExportToExcell extends LightningElement {

    @api tabledata;
    @api tabledatacolumns;
    @api filename;

    async handleExportDataClick(event){
        
        console.log(JSON.stringify(this.tabledata));
        console.log(JSON.stringify(this.tabledatacolumns));
        console.log(this.filename);

        let columnHeader = [];
        let jsonKeys = [];
        //var tabledatacolumns = this.tabledataTableResponseWrappper.lsttabledataTableColumns;
        //var tabledata  = this.selectedRecords;
        
        for (let i = 0; i < this.tabledatacolumns.length; i++) { 
        
            jsonKeys.push(this.tabledatacolumns[i].fieldName);
        
            columnHeader.push(this.tabledatacolumns[i].label);
        }
        console.log(jsonKeys);
        console.log(columnHeader);

        let csvIterativetabledata;  
        let csvSeperator  
        let newLineCharacter;  
        csvSeperator = ",";  
        newLineCharacter = "\n";  
        csvIterativetabledata = "";  
        csvIterativetabledata += columnHeader.join(csvSeperator);  
        csvIterativetabledata += newLineCharacter;  
        for (let i = 0; i < this.tabledata.length; i++) {  
        let counter = 0;  
        for (let iteratorObj in jsonKeys) {  
            let tabledataKey = jsonKeys[iteratorObj];  
            if (counter > 0) {  csvIterativetabledata += csvSeperator;  }  
            if (  this.tabledata[i][tabledataKey] !== null &&  
                    this.tabledata[i][tabledataKey] !== undefined  
            ) {  csvIterativetabledata += '"' + this.tabledata[i][tabledataKey] + '"';  
            } else {  csvIterativetabledata += '""';  
            }  
            counter++;  
        }  
        csvIterativetabledata += newLineCharacter;  
        }  
        console.log("csvIterativetabledata", csvIterativetabledata);  
        this.hreftabledata = "tabledata:text/csv;charset=utf-8," + encodeURI(csvIterativetabledata);  

        //var filename = `${this.selectedProgram}.csv`.replace(" ", "_");
        
        var uri = `data:text/xls;charset=utf-8,${encodeURIComponent(csvIterativetabledata)}`;
        if (navigator.msSaveBlob) {
        // IE 10+
        var blob = new Blob([csv], { type: "text/csv;charset=utf-8;" });
        navigator.msSaveBlob(blob, filename);
        } else {
        var link = document.createElement("a");
        link.setAttribute("download", this.filename);
        link.href = uri;
        link.style = "visibility:hidden";
        //link.target = '_self';
        //link.hidden = false;        // "visibility:hidden";
        link.click();
        }
    }
}