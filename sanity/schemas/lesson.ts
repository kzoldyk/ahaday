import { defineField, defineType } from 'sanity';

export const lessonSectionType = defineType({
  name: 'lessonSection',
  title: 'Lesson Section',
  type: 'object',
  fields: [
    defineField({
      name: 'heading',
      title: 'Heading',
      type: 'string',
      validation: (Rule) => Rule.required(),
    }),
    defineField({
      name: 'body',
      title: 'Body Text',
      type: 'text',
      rows: 4,
      validation: (Rule) => Rule.required(),
    }),
  ],
});

export const lessonType = defineType({
  name: 'lesson',
  title: 'Lesson',
  type: 'document',
  fields: [
    defineField({
      name: 'id',
      title: 'Lesson ID',
      type: 'slug',
      description: 'Unique lesson ID e.g. lesson-001',
      options: {
        source: 'title',
        maxLength: 96,
      },
      validation: (Rule) => Rule.required(),
    }),
    defineField({
      name: 'title',
      title: 'Title',
      type: 'string',
      validation: (Rule) => Rule.required(),
    }),
    defineField({
      name: 'category',
      title: 'Category',
      type: 'string',
      options: {
        list: [
          { title: 'Health & Body Basics', value: 'health' },
          { title: 'Communication & Confidence', value: 'communication' },
        ],
        layout: 'radio',
      },
      validation: (Rule) => Rule.required(),
    }),
    defineField({
      name: 'tags',
      title: 'Tags',
      type: 'array',
      of: [{ type: 'string' }],
      options: {
        layout: 'tags',
      },
      initialValue: [],
    }),
    defineField({
      name: 'estimatedMinutes',
      title: 'Estimated Reading Time (Minutes)',
      type: 'number',
      initialValue: 2,
      validation: (Rule) => Rule.required().min(1).max(10),
    }),
    defineField({
      name: 'hook',
      title: 'Hook',
      type: 'text',
      rows: 3,
      description: 'Opening 2-3 lines that make the reader curious',
      validation: (Rule) => Rule.required(),
    }),
    defineField({
      name: 'sections',
      title: 'Sections',
      type: 'array',
      of: [{ type: 'lessonSection' }],
      validation: (Rule) => Rule.required().min(2),
    }),
    defineField({
      name: 'example',
      title: 'Real-world Example',
      type: 'text',
      rows: 3,
    }),
    defineField({
      name: 'commonMistake',
      title: 'Common Mistake',
      type: 'text',
      rows: 3,
    }),
    defineField({
      name: 'reflection',
      title: 'Daily Reflection Prompt',
      type: 'text',
      rows: 2,
      validation: (Rule) => Rule.required(),
    }),
    defineField({
      name: 'takeaway',
      title: 'Key Takeaway',
      type: 'text',
      rows: 2,
      validation: (Rule) => Rule.required(),
    }),
    defineField({
      name: 'source',
      title: 'Credible Source / Reference',
      type: 'string',
      validation: (Rule) => Rule.required(),
    }),
    defineField({
      name: 'reviewDate',
      title: 'Fact Review Date',
      type: 'date',
    }),
    defineField({
      name: 'publishedAt',
      title: 'Published At',
      type: 'datetime',
      initialValue: () => new Date().toISOString(),
      validation: (Rule) => Rule.required(),
    }),
  ],
  preview: {
    select: {
      title: 'title',
      category: 'category',
    },
    prepare({ title, category }) {
      return {
        title,
        subtitle: category === 'health' ? '❤️ Health' : '💬 Communication',
      };
    },
  },
});
