import { LightningElement, api, wire, track } from 'lwc';
import getToDoItems from '@salesforce/apex/ToDoActionController.getToDoItems';

const ICONS = {
    Task: 'standard:task',
    Event: 'standard:event',
    Case: 'standard:case',
    Quote: 'custom:custom63',
    Consent: 'custom:custom20'
};
const COLUMNS = [
    {
        label: 'Action',
        fieldName: 'actionLink',
        type: 'url',
        initialWidth: 320, // Set width in pixels
        typeAttributes: {
            label: { fieldName: 'action' },
            target: '_blank'
        }
    },
    {
        label: 'Type',
        fieldName: 'type',
        type: 'text',
        initialWidth: 100,
        cellAttributes: {
            iconName: { fieldName: 'iconName' }
        }
    },
    {
        label: 'Due Time',
        fieldName: 'dueTime',
        type: 'date',
        initialWidth: 180,
        typeAttributes: {
            year: 'numeric',
            month: 'short',
            day: 'numeric',
            hour: '2-digit',
            minute: '2-digit'
        }
    }
];

export default class Lwc_todoActions extends LightningElement {
    @api recordId;
    columns = COLUMNS;

    @track allTodos = [];
    @track filteredTodos = [];
    @track filterType = 'All';

    typeOptions = [
        { label: 'All', value: 'All' },
        { label: 'Task', value: 'Task' },
        { label: 'Event', value: 'Event' },
        { label: 'Case', value: 'Case' },
        { label: 'Quote', value: 'Quote' },
        { label: 'Consent', value: 'Consent' }
    ];

    @wire(getToDoItems, { accountId: '$recordId' })
    wiredTodos({ error, data }) {
        if (data) {
            // Add iconName and sort
            this.allTodos = data.map(item => ({
                ...item,
                iconName: ICONS[item.type] || 'standard:record'
            })).sort((a, b) => new Date(a.dueTime) - new Date(b.dueTime));

            this.applyFilter();
        } else if (error) {
            this.allTodos = [];
            this.filteredTodos = [];
            console.error(error);
        }
    }

    handleFilterChange(event) {
        this.filterType = event.detail.value;
        this.applyFilter();
    }

    applyFilter() {
        if (this.filterType === 'All') {
            this.filteredTodos = this.allTodos;
        } else {
            this.filteredTodos = this.allTodos.filter(todo => todo.type === this.filterType);
        }
    }
}