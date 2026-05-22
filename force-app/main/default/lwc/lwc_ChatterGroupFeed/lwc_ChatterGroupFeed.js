import { LightningElement, api, wire } from 'lwc';
import getGroupIdByName from '@salesforce/apex/ChatterGroupController.getGroupIdByName';

export default class lwc_ChatterGroupFeed extends LightningElement {
    @api groupName; // Chatter Group Name passed as a parameter
    groupId;
    error;

    @wire(getGroupIdByName, { groupName: '$groupName' })
    wiredGroup({ error, data }) {
        if (data) {
            this.groupId = data;
            this.error = undefined;
        } else if (error) {
            this.error = error;
            this.groupId = undefined;
        }
    }

    get hasGroupId() {
        return !!this.groupId;
    }
}