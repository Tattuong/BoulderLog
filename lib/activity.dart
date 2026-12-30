import 'coin_hud.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'wallet.dart';
import 'play.dart';
import 'shop.dart';
import 'ui.dart';

Future<void> initialize(Wallet w) async {}

class Home extends StatefulWidget {
  final Wallet w;
  final Play p;
  const Home(this.w, this.p, {super.key});
  @override
  State<Home> createState() => _HomeState();
}

Future<void> record(Wallet w, Map entry) => w.change((s, l) {
  final v = Map<String, dynamic>.from(entry);
  l.removeWhere((e) => e['id'] == v['id']);
  if (v['sent'] == true && s['sent.${v["id"]}'] != true) {
    w.reward(s);
    s['sent.${v["id"]}'] = true;
  }
  l.insert(0, v);
});
int bestGrade(List<Map> rows) => rows
    .where((e) => e['sent'])
    .fold<int>(-1, (a, e) => e['grade'] > a ? e['grade'] : a);
String summary(List<Map> rows) => rows
    .map(
      (v) =>
          "${v['date']} • ${v['name']} • V${v['grade']} • ${v['sent'] ? 'Sent' : 'Project'} • ${v['tries']} tries • ${v['place']}",
    )
    .join('\n');

class _HomeState extends State<Home> {
  Wallet get w => widget.w;
  int grade = 3;
  String filter = 'All', query = '';
  bool trends = false;
  Color get tag => w.active(Item.first)
      ? const Color(0xff10657b)
      : w.active(Item.second)
      ? const Color(0xffac3621)
      : w.active(Item.rare)
      ? const Color(0xff866008)
      : ink;
  Future<void> log(bool sent, [Map? existing]) async {
    int tries = existing?['tries'] ?? 1, level = existing?['grade'] ?? grade;
    String name = existing?['name'] ?? '',
        place = existing?['place'] ?? w.value('place') ?? '',
        date = existing?['date'] ?? w.today,
        notes = existing?['notes'] ?? '',
        style = existing?['style'] ?? 'Vertical';
    final ok = await form<bool>(
      context,
      existing == null ? 'Log a boulder' : 'Update boulder',
      (ctx, set) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          input('Problem name or color', name, (s) => name = s, limit: 40),
          input('Gym or crag', place, (s) => place = s),
          Row(
            children: [
              DropdownButton<int>(
                value: level,
                items: [
                  for (int i = 0; i <= 17; i++)
                    DropdownMenuItem(value: i, child: Text('V$i')),
                ],
                onChanged: (n) => set(() => level = n!),
              ),
              const Spacer(),
              TextButton.icon(
                onPressed: () async {
                  final d = await showDatePicker(
                    context: ctx,
                    initialDate: DateTime.parse(date),
                    firstDate: DateTime(1970),
                    lastDate: DateTime.now(),
                  );
                  if (d != null) set(() => date = dayKey(d));
                },
                icon: const Icon(Icons.calendar_today),
                label: Text(date),
              ),
            ],
          ),
          chips(
            ['Slab', 'Vertical', 'Overhang', 'Roof', 'Traverse'],
            style,
            (v) => set(() => style = v),
          ),
          Row(
            children: [
              Expanded(child: Text('Attempts', style: txt(16))),
              IconButton(
                tooltip: 'Minus attempt',
                onPressed: tries <= 1 ? null : () => set(() => tries--),
                icon: const Icon(Icons.remove),
              ),
              Text('$tries', style: txt(21)),
              IconButton(
                tooltip: 'Plus attempt',
                onPressed: tries >= 999 ? null : () => set(() => tries++),
                icon: const Icon(Icons.add),
              ),
            ],
          ),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            value: sent,
            title: Text(sent ? 'Completed' : 'Still working'),
            onChanged: (v) => set(() => sent = v),
          ),
          input('Moves to remember', notes, (v) => notes = v, limit: 800),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Save climb'),
          ),
          if (existing != null)
            TextButton(
              onPressed: () async {
                if (await confirm(ctx, 'Delete this climb?') && ctx.mounted) {
                  Navigator.pop(ctx, false);
                }
              },
              child: const Text('Delete climb'),
            ),
        ],
      ),
    );
    if (ok == false && existing != null) {
      await w.remove(existing['id']);
      return;
    }
    if (ok != true) return;
    await record(w, {
      'id': existing?['id'] ?? uid(),
      'date': date,
      'name': name.trim().isEmpty ? '$style • V$level' : name.trim(),
      'place': place.trim(),
      'grade': level,
      'notes': notes.trim(),
      'tries': tries,
      'sent': sent,
      'style': style,
    });
    await w.save('place', place.trim());
    if (mounted) {
      setState(() {
        grade = level;
        filter = 'All';
        query = '';
        trends = false;
      });
    }
  }

  Widget stats(List<Map> rows) {
    final sends = rows.where((e) => e['sent']).toList();
    final best = bestGrade(rows);
    final sessions = rows.map((e) => e['date']).toSet().length;
    final attempts = rows.fold<int>(0, (n, e) => n + (e['tries'] as int));
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        gap,
        Text(
          '${sends.length} ${sends.length == 1 ? 'send' : 'sends'}   /   $attempts ${attempts == 1 ? 'attempt' : 'attempts'}',
          style: txt(20),
        ),
        Text(
          '$sessions climbing ${sessions == 1 ? 'day' : 'days'}   •   Best grade ${best < 0 ? "—" : "V$best"}',
        ),
        gap,
        for (final s in [
          'Slab',
          'Vertical',
          'Overhang',
          'Roof',
          'Traverse',
        ]) ...[
          Text(
            '$s   ·   ${sends.where((e) => e["style"] == s).length} sends',
            style: txt(14),
          ),
          progress(
            sends.where((e) => e['style'] == s).length /
                (sends.isEmpty ? 1 : sends.length),
            tag,
          ),
          gap,
        ],
        if (w.active(Item.toolC)) ...[
          label('Sends by grade'),
          for (int i = 0; i <= 17; i++)
            if (rows.any((e) => e['grade'] == i))
              ListTile(
                leading: Text('V$i'),
                title: progress(
                  sends.where((e) => e['grade'] == i).length /
                      (sends.isEmpty ? 1 : sends.length),
                  w.tone,
                ),
                trailing: Text('${sends.where((e) => e["grade"] == i).length}'),
              ),
        ],
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final all = w.groups;
    final rows =
        all
            .where(
              (e) =>
                  (filter == 'All' || (filter == 'Sent') == e['sent']) &&
                  "${e['name']} ${e['place']} ${e['notes']}"
                      .toLowerCase()
                      .contains(query.toLowerCase()),
            )
            .toList()
          ..sort((a, b) => b['date'].compareTo(a['date']));
    final total = all.where((e) => e['sent']).length;
    final orange = w.active(Item.coral) || w.active(Item.sea)
        ? w.tone
        : const Color(0xffcb490c);
    return Scaffold(
      backgroundColor: Color.alphaBlend(
        w.tint?.withValues(alpha: .15) ?? Colors.transparent,
        const Color(0xfffff5df),
      ),
      body: SafeArea(
        top: false,
        child: CustomScrollView(
          slivers: [
            SliverToBoxAdapter(
              child: Container(
                height: 222,
                padding: EdgeInsets.fromLTRB(
                  18,
                  MediaQuery.paddingOf(context).top + 6,
                  12,
                  12,
                ),
                decoration: const BoxDecoration(
                  image: DecorationImage(
                    image: AssetImage('assets/landscape.jpg'),
                    fit: BoxFit.cover,
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          color: ink,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 5,
                          ),
                          child: Text(
                            'BOULDER / LOG',
                            style: txt(
                              15,
                              Colors.white,
                              950,
                            ).copyWith(letterSpacing: 1),
                          ),
                        ),
                        const Spacer(),
                        CoinButton(w, () => openShop(context, w, widget.p)),
                      ],
                    ),
                    const Spacer(),
                    Container(
                      color: ink,
                      padding: const EdgeInsets.all(8),
                      child: Text(
                        '$total SENDS    ${all.length - total} PROJECTS',
                        style: txt(13, Colors.white),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            SliverToBoxAdapter(
              child: Container(
                color: const Color(0xff212222),
                padding: const EdgeInsets.all(12),
                child: Column(
                  children: [
                    Row(
                      children: [
                        IconButton(
                          tooltip: 'Lower grade',
                          onPressed: grade == 0
                              ? null
                              : () => setState(() => grade--),
                          icon: const Icon(Icons.remove, color: Colors.white),
                        ),
                        Expanded(
                          child: Column(
                            children: [
                              Text(
                                'V$grade',
                                style: const TextStyle(
                                  fontFamily: 'sans-serif-black',
                                  fontSize: 42,
                                  height: 1,
                                  color: Colors.white,
                                  fontWeight: FontWeight.w900,
                                ),
                              ),
                              Text(
                                'GRADE',
                                style: txt(
                                  11,
                                  Colors.white70,
                                ).copyWith(letterSpacing: 2),
                              ),
                            ],
                          ),
                        ),
                        IconButton(
                          tooltip: 'Higher grade',
                          onPressed: grade == 17
                              ? null
                              : () => setState(() => grade++),
                          icon: const Icon(Icons.add, color: Colors.white),
                        ),
                      ],
                    ),
                    Slider(
                      value: grade.toDouble(),
                      max: 17,
                      divisions: 17,
                      activeColor: const Color(0xffffa444),
                      inactiveColor: Colors.white24,
                      onChanged: (v) => setState(() => grade = v.round()),
                    ),
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton(
                            style: OutlinedButton.styleFrom(
                              foregroundColor: Colors.white,
                              minimumSize: const Size(40, 46),
                            ),
                            onPressed: () => log(false),
                            child: const Text('Project'),
                          ),
                        ),
                        space,
                        Expanded(
                          child: FilledButton.icon(
                            style: FilledButton.styleFrom(
                              backgroundColor: orange,
                            ),
                            onPressed: () => log(true),
                            icon: const Icon(Icons.flag),
                            label: const Text('Send'),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            SliverPadding(
              padding: const EdgeInsets.symmetric(horizontal: 18),
              sliver: SliverToBoxAdapter(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Wrap(
                      alignment: WrapAlignment.spaceBetween,
                      children: [
                        for (final a in ['Logbook', 'Trends'])
                          TextButton(
                            onPressed: () =>
                                setState(() => trends = a == 'Trends'),
                            child: Text(
                              a,
                              style: txt(
                                17,
                                (a == 'Trends') == trends ? w.tone : mist,
                              ),
                            ),
                          ),
                        if (w.active(Item.toolB))
                          IconButton(
                            tooltip: 'Copy log',
                            onPressed: () {
                              if (rows.isNotEmpty) {
                                Clipboard.setData(
                                  ClipboardData(text: summary(rows)),
                                );
                                toast(context, 'Copied log');
                              } else {
                                toast(context, 'No climbs to copy');
                              }
                            },
                            icon: const Icon(Icons.copy),
                          ),
                        if (!trends)
                          IconButton(
                            tooltip: 'Find climbs',
                            onPressed: () {
                              String v = query;
                              form(
                                context,
                                'Find climbs',
                                (c, set) => Column(
                                  children: [
                                    input(
                                      'Name, location or notes',
                                      query,
                                      (s) => v = s,
                                    ),
                                    FilledButton(
                                      onPressed: () {
                                        setState(() => query = v.trim());
                                        Navigator.pop(c);
                                      },
                                      child: const Text('Search'),
                                    ),
                                  ],
                                ),
                              );
                            },
                            icon: const Icon(Icons.search),
                          ),
                      ],
                    ),
                    if (w.active(Item.toolA))
                      Text(
                        'Send rate   ${all.isEmpty ? "—" : "${(100 * total / all.length).round()}%"}',
                        style: txt(15, tag),
                      ),
                    if (trends)
                      stats(all)
                    else ...[
                      chips(
                        ['All', 'Projects', 'Sent'],
                        filter,
                        (s) => setState(() => filter = s),
                      ),
                      if (query.isNotEmpty)
                        InputChip(
                          label: Text(query),
                          onDeleted: () => setState(() => query = ''),
                        ),
                      if (rows.isEmpty) ...[
                        gap,
                        Icon(
                          w.active(Item.rare) ? Icons.terrain : Icons.route,
                          color: tag,
                          size: 35,
                        ),
                        gap,
                        Text(
                          all.isEmpty
                              ? 'Pick a grade above. Save a project to track attempts or a send for a completed climb.'
                              : 'No matching climbs.',
                          style: txt(16, tag, 700),
                        ),
                      ],
                    ],
                  ],
                ),
              ),
            ),
            if (!trends)
              SliverList.builder(
                itemCount: rows.length,
                itemBuilder: (ctx, i) {
                  final e = rows[i];
                  return ListTile(
                    onTap: () => log(e['sent'], e),
                    leading: Container(
                      padding: const EdgeInsets.all(8),
                      color: tag,
                      child: Text(
                        "${w.active(Item.rare) ? '▲ ' : ''}V${e['grade']}",
                        style: txt(15, Colors.white),
                      ),
                    ),
                    title: Text(e['name'], style: txt(17)),
                    subtitle: Text(
                      "${e['date']}   ${e['place']}\n${e['style']} · ${e['tries']} ${e['tries'] == 1 ? 'attempt' : 'attempts'}",
                    ),
                    trailing: Icon(
                      e['sent'] ? Icons.check_circle : Icons.pending_outlined,
                      color: tag,
                    ),
                  );
                },
              ),
            const SliverToBoxAdapter(child: SizedBox(height: 40)),
          ],
        ),
      ),
    );
  }
}
