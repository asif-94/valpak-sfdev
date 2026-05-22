import { LightningElement, wire, api, track } from 'lwc';
import getUserMessages from '@salesforce/apex/toDoListController.getUserMessages';

export default class ToDoList extends LightningElement {
    @track messages = [];
    @track error;

    @api scrollDirection = 'horizontal';
    @api scrollSpeed = 10;
    @api pauseOnHover = false;
    @api fadeWidth = 10;

    @wire(getUserMessages)
    wiredMessages({ error, data }) {
        if (data) {
            this.messages = data;
            this.error = undefined;
        } else if (error) {
            this.error = error;
            this.messages = [];
        }
    }

    get isHorizontal() {
        return this.scrollDirection === 'horizontal';
    }

    get containerClass() {
        return this.isHorizontal ? 'marquee-horizontal' : 'marquee-vertical';
    }

    get dynamicStyle() {
        const speed = Number(this.scrollSpeed) || 10;
        const fade = Number(this.fadeWidth) || 10;
        return `--scroll-speed:${speed}s; --fade-width:${fade}%;`;
    }
}