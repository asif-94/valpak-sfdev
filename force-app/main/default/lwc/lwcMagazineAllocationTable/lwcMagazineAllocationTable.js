import { LightningElement,api ,track} from 'lwc';
import { NavigationMixin } from 'lightning/navigation';
import Title from '@salesforce/schema/Contact.Title';

export default class LwcMagazineAllocationTable extends NavigationMixin(LightningElement)  {
    @api  allocationdata = [];
    @track sortedData = []; // This will hold the sorted data
    @track sortBy = 'Account'; // Default sorting column
    @track sortDirection = 'asc'; // Default sorting order
   columns = [
       
    {
        label: 'Account',
        fieldName: 'AccounLink', // Field for generated Account URL
        type: 'url',
        typeAttributes: {
            label: { fieldName: 'Account' }, // Label as Account Name
            target: '_blank', // Open the link in a new tab
        },sortable: true
    },

    { label: 'Ext Id', fieldName: 'ClientExtId' ,sortable: true},

    {
        label: 'Contract',
        fieldName: 'ContractLink', // Field for generated Account URL
        type: 'url',
        typeAttributes: {
            label: { fieldName: 'Contract' }, // Label as Account Name
            target: '_blank', // Open the link in a new tab
        },sortable: true
    },
    { label: 'Acct Owner', fieldName: 'ContractOwnerName'},
    {
        label: 'Product Type',
        fieldName: 'productType',
        type: 'text',
        cellAttributes: { style: { fieldName: 'typeColorStyle' } },sortable: true
    },

    { label: 'Product', fieldName: 'ProductName' ,sortable: true},
    
    { label: 'Mail Qty', fieldName: 'Quantity',sortable: true },
    { label: 'Promo', fieldName: 'Discount_Promotion',sortable: true },
    { label: 'Ad Rev', fieldName: 'TotalPrice', Title:"Ad Revenue is Proportionated Revenue of this Page from this Sales", type: 'currency',sortable: true },
    { label: 'Order Rev', fieldName: 'TotalOrderPrice', Title:"Total Order Revenue of this Sale", type: 'currency',sortable: true },
    { label: 'Total Balance Due', fieldName: 'TotalBalanceDue', type: 'currency',sortable: true },
    {
        label: 'Ad Req',
        fieldName: 'AdReqLink', // Field for generated Account URL
        type: 'url',
        typeAttributes: {
            label: { fieldName: 'AdReq' }, // Label as Account Name
            href: (row) => row.caseLink !== 'Not Available' ? '/'+row.CaseId  : '',
            // Set target to '_blank' for valid links, '_self' for Not Available
            target: (row) => row.caseLink !== 'Not Available' ? '_blank' : ''
    

        },sortable: true
    },
    { label: 'Ad Req Status', fieldName: 'Status' ,sortable: true},
    {
        label: 'Graphic#',
        fieldName: 'graphurl', // Field for generated Account URL
        type: 'url',
        typeAttributes: {
            label: { fieldName: 'externalgraphid' }, // Label as Account Name
            target: '_blank', // Open the link in a new tab
        },sortable: true
    },
    { label: 'Selling Market', fieldName: 'Franchise',sortable: true },
    { label: 'Order At', fieldName: 'OrderAtFormatted', sortable: true },
];

   

        // Getter to process data and sort it
        get processallocationdata() {
            let formattedData = this.allocationdata.map((row) => ({
                ...row,
                Account:row.AccountName,
            AccounLink:'/'+row.AccountId,
            Contract:row.ContractNumber,
            ContractLink:'/'+row.ContractId,
            AdReq:row.CaseNumber,
            //AdReqLink:'/'+row.CaseId,
           
            //caseLink: row.caseId ? `/case/${row.caseId}` : 'Not Available'  // Add 'caseLink' or default text
           // typeColorClass: this.getRowClass(row.productType),
           typeColorStyle: this.getRowStyle(row.productType),
           AdReqLink:row.CaseId ? '/'+row.CaseId : 'Not Available',
           graphurl:row.graphicLinks,
           externalgraphid:row.extGgraphicId, 
           OrderAt: row.OrderAt, 
           OrderAtFormatted: this.formatDate(row.OrderAt),
            
            }));
    
            // Apply sorting to the processed data
            return this.sortData(formattedData, this.sortBy, this.sortDirection);
        }

// Map Product Type to CSS classes
getRowClass(productType) {
    const classMapping = {
        '2P': 'product-type-1',
        'Back': 'product-type-2',
        'CSI': 'product-type-3',
        'Front': 'product-type-4',
        'Full': 'product-type-5',
        'Half': 'product-type-6',
        'Insert': 'product-type-7',
        'PostCard': 'product-type-8',
        'Third': 'product-type-9',
    };
    return classMapping[productType] || 'default-type';
}

getRowStyle(productType) {
    const styleMapping = {
        '2P': 'background-color: #FF5733; color: white;',
        'Back': 'background-color: #fdfd96; color: #333333;',
        'CSI': 'background-color: #C70039; color: white;',
        'Front': 'background-color: #f0f8ff; color: #333333;',
        'Full': 'background-color: #f0e68c; color: #333333;',
        'Half': 'background-color:  #e0f7fa; color: #333333;',
        'Insert': 'background-color: #581845; color: white;',
        'PostCard': 'background-color: #1ABC9C; color: white;',
        'Third': 'background-color: #F39C12; color: black;',


    };
    return styleMapping[productType] || 'background-color: #f4f6f9; color: black;';
}
    // Handle sorting when a column header is clicked
    handleSort(event) {
        this.sortBy = event.detail.fieldName;
        this.sortDirection = event.detail.sortDirection;

        // Update the sorted data after sorting
        this.sortedData = this.sortData([...this.allocationdata], this.sortBy, this.sortDirection);
    }
// Function to sort the data based on column and direction
    sortData(data, fieldName, direction) {
        return [...data].sort((a, b) => {
            let aValue;
            let bValue;

            if (fieldName === 'OrderAtFormatted') {
                aValue = a.OrderAt ? new Date(a.OrderAt).getTime() : 0;
                bValue = b.OrderAt ? new Date(b.OrderAt).getTime() : 0;
            } else {
                aValue = a[fieldName] || '';
                bValue = b[fieldName] || '';

                if (typeof aValue === 'string') aValue = aValue.toLowerCase();
                if (typeof bValue === 'string') bValue = bValue.toLowerCase();
            }

            const comparison = aValue > bValue ? 1 : aValue < bValue ? -1 : 0;
            return direction === 'asc' ? comparison : -comparison;
        });
    }

    connectedCallback() {
        if (this.allocationdata) {
            this.sortedData = this.sortData([...this.allocationdata], this.sortBy, this.sortDirection);
        }
    }


    formatDate(dateString) {
    if (!dateString) {
        return '';
    }

    const date = new Date(dateString);

    return new Intl.DateTimeFormat('en-US', {
        month: 'numeric',
        day: 'numeric',
        year: 'numeric',
        hour: '2-digit',
        minute: '2-digit',
        hour12: true
    }).format(date);
}
}